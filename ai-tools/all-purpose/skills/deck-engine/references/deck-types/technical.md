# Deck type: technical

## When to use
Engineers, architects, or technical leads evaluating a design, a migration,
an incident, or a new system — an audience that will check your reasoning
and wants to see the trade-offs, not just the conclusion.

## Arc
1. **Context** — what exists today, drawn, so everyone shares one picture.
2. **Problem** — what breaks or doesn't scale, with evidence (metrics, incidents).
3. **Constraints and goals** — including explicit non-goals; most design
   arguments are really disagreements about these.
4. **Options** — two to four, each with the same criteria, so the comparison
   is fair and visibly so.
5. **Proposal** — the chosen option and why it wins on the criteria.
6. **How it works** — architecture and the key flows; one diagram per idea.
7. **Migration and rollout** — steps, reversibility, how you'll know it works.
8. **Risks and open questions** — what you're unsure of, and what you need from the room.

## Titles
Descriptive titles are fine ("Write path after the change"); the audience
reads the diagram, not the title. Use the system's real component names.

## Length and density
Higher density is acceptable — this audience reads. Prefer diagrams and
tables to bullets: a sequence diagram beats five bullets about a flow.
Code only when the exact shape matters, and then a short excerpt.

## Numbers
Precise, with units and percentiles (p99 latency 340 ms, not "fast").
State where each number came from — a load test, production, an estimate.

## Default rules
- Every diagram uses the same notation and the same names for the same components.
- Before/after diagrams share a layout so the change is visible.
- Options compared on identical criteria, in a table.
- Label estimates as estimates.
- End with explicit open questions, not "Questions?".

## Review lens
- Were the alternatives treated fairly, or set up to lose?
- Are the non-goals stated?
- Is the rollback path clear?
- Could an engineer not in the room rebuild the argument from the slides?

## Common failures
- Jumping to the solution before the room agrees on the problem.
- One giant architecture diagram that shows everything and explains nothing.
- Hiding the hard part (migration, data, failure modes) at the end, short on time.
