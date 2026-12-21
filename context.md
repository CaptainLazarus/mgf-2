# Context handoff

## Presentation work

- Main file: `presentation.md`.
- The deck explains the head-driven fragment parser and its H-cover algorithm.
- Keep the presentation visual: each operation gets an intuition/explanation
  slide first, followed by pseudocode slides.
- Current seeding structure:
  - epsilon-seeding intuition slide;
  - observed-terminal seeding intuition slide;
  - boundary-seeding intuition slide;
  - one pseudocode slide for epsilon + terminal seeding;
  - one pseudocode slide for left/right boundary seeding.
- Diagrams are in `paper/images/`:
  - `epsilon productions.drawio.png`
  - `terminal_seed.drawio.png`
  - `boundary_seeding.drawio.png`
  - `h_cover.drawio.png`
- Diagram layout: image on the left, “Why?” explanation on the right.

## Technical conventions

- H-item convention verified against Satta & Stock’s original paper:
  `P(r,s,t)` covers RHS symbols `s+1 ... t`.
- Projection is a unary H-cover relation.
- Epsilon seeding adds `Complete(A)` to every diagonal cell for explicit
  `A -> ε` productions; the item is enqueued only when newly added.
- Terminal seeding uses the conceptual one-based position `i` but the input
  implementation uses `input[i-1]` and inserts into `T[i-1,i]`.
- Boundary seeding permits a virtual missing sibling at the left or right
  fragment boundary.
- Avoid using “recognition” as a vague catch-all in the presentation; prefer
  chart filling, seeding, deriving, or processing.

## Compiling the deck

Compile after presentation changes:

```bash
marp --html --allow-local-files presentation.md
marp --pdf --allow-local-files presentation.md
```

`watch_presentation.sh` runs Marp in watch mode for automatic recompilation.

## Schedule

- Progress and the stop point were recorded in the actual schedule at
  `/home/captainlazarus/Projects/schedule/projects.md`, not in the repository
  review file.
- The user had reached their limit for the day; continue the visual pass later.
