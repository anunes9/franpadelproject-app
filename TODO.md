# TODO

Terms below are defined in [GLOSSARY.md](./GLOSSARY.md).

## Module Completion and Module states

Module Completion is worked out from the Module's current content (ADR 0008); the manual "mark as done" is gone.

- [x] Derive Module Completion from the Module's current content: Quiz Pass (only when the Module has a Quiz) + Exercise Completion of every Exercise currently in the Module
- [x] A Module with neither a Quiz nor Exercises is complete for everyone
- [x] Adding an Exercise or a Quiz to a Module removes Module Completion from Clients who no longer meet it
- [x] Derive Locked: a Module is Locked unless it is first in its Course or the previous Module has Module Completion; a Player's Level never locks anything
- [x] Derive Available / In Progress / Completed for a Client's Module (replaces `locked/current/done`)
- [ ] Derive Course Completion: Module Completion of every Module in a non-Planned Course
- [ ] Show a Course with no Modules (Advanced) as Planned / coming soon
- [x] Replace the stored `UserModuleProgress` status/progress with derived values and remove the manual "mark as done" (the table is dropped)
- [x] Wire `exercisesDone` in `CourseModule.dashboard_stats_for` to real Exercise Completions

## Undo Exercise Completion

- [ ] Let a Client undo an Exercise Completion
- [ ] Undoing it removes Module Completion (and Course Completion) and re-locks the following Modules, even ones already started

## Quizzes

See [docs/specs/Quizzes.md](docs/specs/Quizzes.md).

- [x] At most one Quiz per Module, questions and answers in PT and EN, managed by Admins
- [x] Record Quiz Attempts with their score; Clients may retake as often as they like
- [x] Quiz Pass at ≥ 80%, never lost by later attempts or by editing the Quiz's questions
- [x] Count Quiz Attempts towards In Progress, and Quiz Pass towards Module Completion

## Topics as a fixed, bilingual list

Topics are free text on Modules, Portuguese only; Exercises use a separate `category` (Technical/Tactical).

- [ ] Introduce Topics as a curated list with PT and EN names, managed by Admins
- [ ] Modules and Exercises each reference many Topics from that list
- [ ] Migrate existing Module topic strings onto the list (merge near-duplicates, e.g. "Volley" / "1º Volley")
- [ ] Drop Exercise `category`; filter Exercises by Topic instead

## Roles and Clubs

See [docs/specs/CoachClassGroups.md](docs/specs/CoachClassGroups.md) and ADR 0006.

- [x] Every account has one role: Admin, Club Manager or Coach, shown on the profile
- [x] Admins create Clubs and Club Managers and link Managers to Clubs
- [x] Club Managers invite Coaches by email; the Coach sets their own password
- [x] Club overview with Coaches (and their Course progress), Class Groups, Players and Break Periods
- [x] Removing a Coach, refused while they own Class Groups
- [ ] Password reset
- [ ] Passwordless sign-in with one-time codes and email verification

## Class Groups and Training Plans

- [x] Coaches create Class Groups; the whole Training Plan is generated up front, skipping Break Periods
- [x] Club Managers create Class Groups for a Coach of a Club they manage, choosing the Coach
- [x] Move, skip, add and mark Classes done; pick each Class's Exercises
- [x] Edit a group's Players and schedule, rename it, regenerate its plan on request
- [x] The clash rule for Coaches and Players
- [x] Managers reassign a group to another Coach of the Club
- [x] Finished groups as history; continue at the next Level by copying the Players
- [ ] Suggest Exercises for a Class automatically

## Assessment of Players

See [docs/specs/PlayerPerformanceProfile.md](docs/specs/PlayerPerformanceProfile.md).

- [x] Record an Evaluation of each Player in an Assessment Class (1–10 Ratings of Profile Areas and Strokes)
- [x] Performance Profile: radar of Areas, Strokes bar chart with trend, items to improve, history

## Boards

See [docs/specs/Boards.md](docs/specs/Boards.md) and ADR 0010.

- [x] Scratch Board: the court in the academy's style, pieces, markings, Steps and animation, kept in the browser until closed
- [x] Save Boards into a Coach's own library, private to them
- [x] An official Board on each Exercise, by Admins, in PT and EN, replacing its image as the court diagram
- [x] "Explain on a board" from an Exercise and from a running Class
- [x] Rotatable text with a marker line, as in the reference diagrams
- [ ] "Save as" a copy of a saved Board
- [ ] Rebuild the existing PNG diagrams as Exercise Boards
