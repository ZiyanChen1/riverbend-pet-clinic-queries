# AI Interaction Log (Ziyan Chen, Claude)

**My rule for the AI:** "Don't write or rewrite any SQL for me. I write it first." I asked only for critiques, explanations and hand-check ideas, then made the fixes and decisions myself and verified every result in SQL Server.

| # | Part | What I had first | What I asked | What the AI pointed out | What I decided and how I verified |
|---|---|---|---|---|---|
| 1 | 1, 2 | Team ERD, design doc and table/data scripts | Which problems Parts 1 and 2 still had before I started my queries ("Only look at the problems") | Unenforced rules, limited data coverage, missing ERD image | Accepted. Compared with the client email and requirements; ran the first two SQL files and reported the issues to the team |
| 2 | 1 | 14 tables with singular names | Whether to rename all tables to plural to match the client email, and the risks with 6 days to the deadline (no code) | Either convention works; email headings are topics, not table names; renaming touches every script and the ERD | Kept singular names. Checked all 14 names against the design and SQL |
| 3 | Q1 | Date window pointed forward; no status or vet; returned 0 rows | Up to 3 problems as hints, without rewriting | Wrong date bound; missing Scheduled filter, primary contact, vet and time order | Added filters, primary contact, vet join and sort. Hand-checked the 7-day list and row count |
| 4 | Q1 | Upper date bound only; duplicate name aliases | Another round of critique | Add lower bound; rename duplicate alias; consider merging person and shelter names | Added lower bound and Vetname. Kept ShelterName as its own column (my decision) |
| 5 | Q2 | Combined No-Show AND Cancelled conditions | Critique of my draft | Statuses are mutually exclusive; check the whole pet history; start from Pet | Used NOT IN (safe because PetID is NOT NULL). Whiskers and Rex returned after the data update |
| 6 | Q3 | Grouped by client and month using invoice totals | Critique; whether ORDER BY is needed; how to check by hand | Group by year, month and category; use Quantity × PriceCharged; fix undefined alias | Accepted. Added up October 2026 vaccine lines by hand; total matched |
| 7 | Q4 | Aggregate in WHERE; no GROUP BY or 30-day filter | Critique of each revision until it ran | Use GROUP BY / HAVING; add date window; adjust threshold to the data | Lowered threshold from 10 to 1; skipped an unnecessary sort. Detail counts matched |
| 8 | Q5 | Owners, pets, appointments and services in one aggregate | Explanation when I didn't understand, then review of my two-step version | Joining everything double-counts bills | Split into pets per owner and bills per owner, joined with LEFT JOIN and ISNULL. John Smith's total matched his invoices |
| 9 | Q6 | Dog/cat OR precedence; no vaccine filter | Examples to explain the hints; whether a shorter version exists | Use the latest vaccine date with MAX and LEFT JOIN to keep never-vaccinated pets | Kept the clearer subquery over a shorter CASE. Daisy and Nala show 2025 dates; never-vaccinated pets show NULL |
| 10 | Q7 | Invoice LEFT JOIN Payment; balance = total − payment | Difference between TotalAmount and PaymentAmount; review of each revision and my comment | Sum payments per invoice first; ISNULL for unpaid invoices | Accepted. Invoice 2 (fully paid) excluded; invoice 3 balance 25 (45 − 20) checked by hand |
| 11 | Q8 | Counted appointments with the Completed filter in WHERE | Why the condition belongs in ON | WHERE on the right-side table removes unmatched pets | Moved filter to ON. Pet counts reconcile to the Pet table |
| 12 | Q9 | Two subqueries and a broken join | How to structure it and calculate the percentage | Use conditional SUM(CASE), 100.0 and ROUND | Rewrote with CASE; defined "past" as before today. Hand counts and percentages matched |
| 13 | Q10 | Grouped by pet-owner pair; returned no rows | Critique of my IN version | Find pets with multiple owners first; IN needs one column | Subquery returns PetID only. Max and Bella give four ownership rows |
| 14 | Q11 | Vaccine UPDATE with an inaccurate comment | Critique, then spelling and grammar check only | PriceCharged preserves old charges | Rewrote the comment myself. Before/after SELECT: prices +5%, PriceCharged unchanged |
| 15 | Q12 | Preview with AND inside NOT IN | Critique of preview and DELETE | Use separate NOT IN conditions; DELETE takes no * | Matching preview and DELETE filters. Deleted appointments 65 and 66 (80 → 78) |
| 16 | 2 | Sample data covered about two months; missing edge cases | Add test data only, following every constraint, with a table of each new row so I could check it | Relative scheduled dates and more pets, invoices and payments; flagged a price assumption | Accepted test data only. Clean rebuild ran without errors; Q2 and Q6 edge cases returned expected rows |
| 17 | 2 | Missing constraint coverage | List up to 6 business rules not enforced by any constraint (no code) | Six rules: four constraint candidates, two needing procedures | Added five constraints. Clean rebuild ran without errors |
| 18 | 2 | Constraint tests used the wrong appointment date | Was the test data the problem, not the index? Other edge cases? | Confirmed; suggested cross-clinic, UPDATE and multi-row tests | Cross-clinic and UPDATE tests both blocked. Decided not to protect Completed slots, since they were checked when first booked |

## What I learned

- Writing the inner subquery and the outer query separately makes the business question easier to solve.
- Small details change results: a filter in WHERE versus ON, NULLs from LEFT JOIN, and joins that double-count.
- AI was useful as a checker, but design judgment stayed with me. For example, I rejected merging person and shelter names into one column, and rejected protecting Completed appointment slots.
- AI was sometimes wrong (it assumed the wrong appointment date in a test), so I verified every result against the data myself.
