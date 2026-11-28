# Class Groups and their Training Plans. A Coach lists and creates their own
# groups; a Club Manager creates groups for the Coaches of a Club they manage,
# choosing the Coach. A group's page is visible to its Coach and to the Club
# Managers of its Club. Anyone else, Admins and Coaches without a Club
# included, gets a 404.
class ClassGroupsController < DashboardController
  include CoachOnly
  include ClassGroupForm
  include ClubScoped

  skip_before_action :require_coach, only: %i[show new create]

  # The week's Classes (this week, or with `week` a date, the week holding
  # it), then the current groups with how far each plan has got. Finished
  # groups are kept apart, as history.
  def index
    today = Academy.today
    week = week_of(params[:week], today)
    finished, current = current_user_groups.includes(training_classes: :course_module).partition(&:finished?)

    render inertia: "ClassGroups/Index", props: {
      today: today.iso8601,
      week: {
        startsOn: week.first.iso8601,
        classes: TrainingClass.week_of(coach: current_user, dates: week).map(&:week_json)
      },
      classGroups: current.map { |group| group.card_json(today: today) },
      finishedGroups: finished.map(&:list_json)
    }
  end

  # The create form, or with `from` a finished group's id, the form for the
  # group continuing it at the next Level (docs/adr/0007).
  # A Club Manager's form is for one of their Clubs, from `club_id`, and also
  # offers that Club's Coaches.
  def new
    continued = continued_group(params[:from])
    club = form_club(continued, params[:club_id])
    render inertia: "ClassGroups/Form", props: class_group_form_props(club).merge(
      levelOptions: ClassGroup.levels.keys,
      clashDates: flash[:clash_dates] || [],
      continuation: continued && continuation_props(continued, club),
      **coach_choice_props(club)
    )
  end

  def create
    continued = continued_group(params.dig(:class_group, :previous_class_group_id))
    club = form_club(continued, params.dig(:class_group, :club_id))
    group = ClassGroup.new(class_group_params(:level, :starts_on).merge(coach: group_coach(club),
                                                                        previous_class_group: continued))

    if group.create_with_plan
      redirect_to class_group_path(group)
    else
      flash_clash_dates(group.clashing_dates)
      redirect_to new_class_group_path(new_form_query(club, continued)), inertia: { errors: form_errors(group) }
    end
  end

  # The group with its whole plan, numbered, beside its Course's Modules and
  # its Club's Break Periods, for the plan's calendar and list.
  def show
    group = ClassGroup.visible_to(current_user).with_finished
                      .includes(:players, training_classes: %i[course_module exercises]).find(params[:id])
    today = Academy.today

    render inertia: "ClassGroups/Show", props: {
      today: today.iso8601,
      classGroup: group.summary_json.merge(previousGroup: previous_group_json(group),
                                           progress: group.progress_json(today: today)),
      classes: group.training_classes.each_with_index.map { |c, index| c.plan_json(number: index + 1) },
      modules: group.course_modules.map(&:plan_json),
      breakPeriods: group.club.break_periods.chronological.map(&:summary_json),
      nameMaxLength: ClassGroup::NAME_MAX_LENGTH,
      nextLevel: next_level_for_continuation(group),
      **plan_editing_props(group),
      **reassignment_props(group)
    }
  end

  private

  # The Club a new group is for: a Coach's own Club; a Club Manager's, the
  # Club of the group it continues, or else the linked Club `club_id`. A Coach
  # without a Club, a Club the user cannot access, and anyone else is a 404.
  def form_club(continued, club_id)
    if current_user.coach?
      current_user.club or raise ActiveRecord::RecordNotFound
    elsif current_user.club_manager?
      continued ? continued.club : find_accessible_club(club_id)
    else
      raise ActiveRecord::RecordNotFound
    end
  end

  # Who teaches the new group: a Coach themselves; for a Club Manager, the
  # active Coach of `club` they chose, or nil (coach: blank) without one.
  def group_coach(club)
    return current_user if current_user.coach?

    club.coaches.find_by(id: params.dig(:class_group, :coach_id))
  end

  # The Coaches a Club Manager chooses from: the Club's active Coaches.
  # Nothing for a Coach, who creates groups for themselves.
  def coach_choice_props(club)
    return {} unless current_user.club_manager?

    { coachOptions: club.coaches.order(:name).map(&:option_json) }
  end

  # Where a refused create returns: the same form, for the same Club.
  def new_form_query(club, continued)
    return { from: continued.id } if continued
    return { club_id: club.id } if current_user.club_manager?

    {}
  end

  # The finished group that a new group continues at the next Level, from its
  # id, or nil without one. A group the user cannot see (a Coach's own, a
  # Club Manager's Clubs'), not finished, or with no next Level is a 404.
  def continued_group(id)
    return if id.blank?

    group = ClassGroup.visible_to(current_user).find(id)
    raise ActiveRecord::RecordNotFound unless group.finished? && group.next_level

    group
  end

  # What the create form starts from when continuing `group`: the next Level,
  # the group's Players still in `club` and, for a Club Manager, its Coach
  # while still active in the Club. Nothing else.
  def continuation_props(group, club)
    props = { from: group.link_json, level: group.next_level,
              playerIds: group.players.where(club: club).alphabetical.map(&:id) }
    return props unless current_user.club_manager?

    props.merge(coachId: (group.coach_id if club.coaches.exists?(group.coach_id)))
  end

  # The next Level, for starting the group that continues a finished one:
  # offered to its owning Coach and to the Club Managers of its Club, who
  # create groups too.
  def next_level_for_continuation(group)
    group.next_level if group.finished? && (group.coach == current_user || current_user.club_manager?)
  end

  # The group this one continues, while the user can still see it.
  def previous_group_json(group)
    previous = group.previous_class_group
    previous.link_json if previous && ClassGroup.visible_to(current_user).exists?(previous.id)
  end

  # What editing the plan needs: the Modules a Class can be added for, which
  # refused edit is a regeneration, and after a refused edit (see
  # TrainingClassesController and PlanRegenerationsController), its clashing
  # dates and which edit it was.
  def plan_editing_props(group)
    {
      moduleOptions: group.course_modules.map(&:option_json),
      regenerationEdit: PlanRegenerationsController::REFUSED_EDIT,
      clashDates: flash[:clash_dates] || [],
      refusedEdit: flash[:refused_edit]
    }
  end

  # Reassigning the group: the Coaches it can go to (none unless the user is a
  # Club Manager), and which refused edit is a reassignment.
  def reassignment_props(group)
    {
      coachOptions: reassignment_coaches(group).map(&:option_json),
      reassignmentEdit: ClassGroupReassignmentsController::REFUSED_EDIT
    }
  end

  # The Coaches a Club Manager can hand `group` to: the other Coaches of its
  # Club. None for anyone else, who cannot reassign.
  def reassignment_coaches(group)
    return User.none unless current_user.club_manager?

    group.club.coaches.where.not(id: group.coach_id).order(:name)
  end

  # The Monday-to-Sunday week holding `date` (YYYY-MM-DD), or `today`'s when
  # it is missing or not a date.
  def week_of(date, today)
    day = begin
      Date.iso8601(date.to_s)
    rescue Date::Error
      today
    end
    day.beginning_of_week..day.end_of_week
  end

  def current_user_groups
    ClassGroup.where(coach: current_user).with_finished.includes(:coach, :players).order(:created_at)
  end
end
