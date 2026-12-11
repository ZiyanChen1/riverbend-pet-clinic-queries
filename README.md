# Riverbend Pet Clinic: Business Queries in SQL Server

Twelve SQL queries answering operational and financial questions for a two-location veterinary clinic (Stockton and Lodi, CA). Written for a 3-person team database project in MSBA 230 Database Management Systems at University of the Pacific (Fall 2026). This repository contains my part of the work.

## What I did

**Wrote the business queries**
- Wrote all 12 owner queries (Part 3) in SQL Server, each with a comment explaining the logic
- Added a hand-check query after each one to confirm the results record by record
- Delivered all queries on schedule; they ran without errors on a clean rebuild of the database and matched the hand-checked results

**Reviewed and improved the team's database**
- Reviewed the team's design and scripts against the client's requirements before starting the queries
- Found business rules that were not enforced and revised the constraints so the database blocks invalid data, such as double-booked vets or pets
- Expanded the sample data with the cases the queries needed (pets never vaccinated, unpaid and partly paid invoices, old cancelled visits), so every query could be tested
- Tested the constraints with inputs that should fail, and confirmed they were blocked

**Kept the team's work consistent**
- Checked calculations against individual records and investigated results that did not match
- Shared every change with the team so the design document and ERD could be updated
- Recommended keeping the existing singular table names instead of renaming all 14 tables close to the deadline, since renaming would have meant changing every script and the ERD

## The database

A 14-table relational database. The tables used in these queries:

| Area | Tables |
|---|---|
| Clinic and staff | Clinic, Veterinarian |
| Clients and pets | Client, Pet, PetOwner (many-to-many, with a primary contact flag) |
| Visits | Appointment, AppointmentService, Service, Prescription |
| Billing | Invoice, Payment |

## Business questions

| # | Question | Key SQL techniques |
|---|---|---|
| Q1 | Scheduled appointments for the next 7 days, with primary contact and vet | Multi-table JOIN, date filters |
| Q2 | Pets that have never had a completed appointment | NOT IN subquery |
| Q3 | Monthly revenue by service category, based on actual prices charged | GROUP BY, SUM(Quantity × PriceCharged) |
| Q4 | Vets with the most completed appointments in the last 30 days | GROUP BY / HAVING |
| Q5 | Owners with more than one pet and their total billed amount | Separate aggregates to avoid double counting, LEFT JOIN, ISNULL |
| Q6 | Dogs and cats with no vaccination in the last 12 months | MAX in subquery, LEFT JOIN to keep never-vaccinated pets |
| Q7 | Invoices with a balance due, largest first | Payments summed per invoice, ISNULL for unpaid invoices |
| Q8 | Pets and completed appointments by species | Filter in ON clause to keep pets with no visits |
| Q9 | Cancellation and no-show rate by clinic | Conditional SUM(CASE), ROUND |
| Q10 | Pets with more than one owner and their main contact | IN subquery |
| Q11 | Raise vaccine prices by 5% without changing past invoices | UPDATE, historical price design |
| Q12 | Delete old cancelled appointments with nothing attached | Preview SELECT, then DELETE with NOT IN |

## Examples of problems I solved

- **Q5 double counting**: joining owners, pets and invoices in one step counted bills more than once. I split it into two separate aggregates (pets per owner, bills per owner) and joined the results.
- **Q8 missing pets**: putting the "Completed" filter in WHERE removed pets with no visits. Moving it to the ON clause kept them in the count.

Tools: SQL Server (T-SQL)
