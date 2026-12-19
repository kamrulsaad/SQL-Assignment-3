# EventHive Event Ticketing System

## Project Overview

EventHive is a PostgreSQL database project designed for an event ticketing and management platform. It manages users (attendees and organizers), scheduled events, and ticket bookings.

The project demonstrates normalized relational schema design alongside four core SQL querying patterns: multi-table joins, correlated existence checks, filtered sorting, and grouped aggregations.

---

## Design Considerations

- The database consists of three interconnected tables: `users`, `events`, and `bookings`.
- **Roles & status:** Both attendees and organizers live in `users` (organizers can book other people's events). Allowed values for `role` and `status` are enforced with `CHECK` constraints.
- Attendance is modeled as a many-to-many relationship resolved through `bookings`, allowing a single user to book the same event multiple times and an event to hold bookings from many users.
- The `users` table serves both attendees and organizers via a `role` column; an organizer can create events and can also book tickets for events hosted by someone else.
- `bookings.total_price` stores a price snapshot calculated at the moment of booking (`tickets_booked * events.price`), ensuring later ticket price updates never alter historical totals.
- Seat availability is strictly bounded (`0 <= available_seats <= total_seats`), preventing overbooking and negative capacities.
- Cancelled bookings remain in `bookings` to preserve audit history and are excluded from confirmed ticket sales and revenue calculations.
- Passwords are stored exclusively as cryptographic hashes, never in plain text.
- Every table includes `created_at` and `updated_at` timestamps populated automatically.

---

## Database Tables

### Users Table

Stores account details for everyone using the platform.

Attributes:

- `id` (Primary Key, auto-incrementing `SERIAL`)
- `name` (required)
- `email` (Unique, required)
- `password` (required, hashed)
- `role` (`'attendee'` or `'organizer'`, default `'attendee'`)
- `created_at`, `updated_at`

---

### Events Table

Stores events created and managed by organizers.

Attributes:

- `id` (Primary Key, auto-incrementing `SERIAL`)
- `title` (required; non-unique so separate events can share a title)
- `description` (required)
- `category` (required)
- `date` (required, timestamp)
- `location` (required)
- `total_seats` (required, greater than `0`)
- `available_seats` (required, between `0` and `total_seats` inclusive)
- `price` (required, `0.00` or more)
- `organizer_id` (Foreign Key referencing `users.id`)
- `created_at`, `updated_at`

---

### Bookings Table

Tracks every ticket reservation made by a user for an event, acting as the junction table between `users` and `events`.

Attributes:

- `id` (Primary Key, auto-incrementing `SERIAL`)
- `event_id` (Foreign Key referencing `events.id`)
- `attendee_id` (Foreign Key referencing `users.id`)
- `tickets_booked` (required, greater than `0`)
- `total_price` (required, `0.00` or more`, fixed at booking time)
- `status` (`'confirmed'` or `'cancelled'`, default `'confirmed'`)
- `created_at`, `updated_at`

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
| --- | :---: | :---: | --- |
| User → Events | 1:N | N:1 | An organizer can create zero or more events. Each event is organized by exactly one user. |
| User → Bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to exactly one user. |
| Event → Bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking is for exactly one event. |
| Users ↔ Events | M:N | M:N | A user can attend many events, and an event can have many attendees. The `bookings` table resolves this relationship and stores ticket quantity, total price, and status. |

---

## ERD

[EventHive Event Ticketing ERD](https://drawsql.app/teams/kamrulsaad/diagrams/eventhive)

---

## `queries.sql` Explanation

All four queries are written in `queries.sql` in sequential order, each clearly labeled with descriptive comments.

---

### Query 1: INNER JOIN

**Requirement:**  
Display the booking history—booking ID, attendee name, event ID, event title, tickets booked, original total price, and status—for all bookings (including cancelled ones), sorted by booking ID ascending.

**Explanation:**  
The `bookings` table is joined to `events` via `event_id` and to `users` via `attendee_id` using `INNER JOIN`. Because foreign key constraints guarantee every booking links to a valid event and user, no records are dropped. Both `'confirmed'` and `'cancelled'` rows are included, and `ORDER BY b.id ASC` orders the output from the earliest booking to the latest.

---

### Query 2: NOT EXISTS

**Requirement:**  
List all events that have never received a booking (returning event ID, title, and category in ascending event ID order).

**Explanation:**  
For each row in `events`, the correlated subquery checks whether any row in `bookings` references its `id`. `NOT EXISTS` retains only events for which that check finds zero matching rows. Events whose bookings were all cancelled still have entries in `bookings` and are therefore excluded.

---

### Query 3: WHERE, AND, and ORDER BY

**Requirement:**  
List `tech` events that have at least one available seat and start on or after `2027-02-01 09:00:00+06`, returning event ID, title, available seats, and price sorted by start time and then event ID (both ascending).

**Explanation:**  
Three filter conditions are combined with `AND`: `category = 'tech'`, `available_seats > 0`, and `date >= DATE('2027-02-01 09:00:00+06')`. Fully booked events are excluded, and `ORDER BY e.date ASC, e.id ASC` breaks any start-time ties.

---

### Query 4: GROUP BY and HAVING

**Requirement:**  
Report events with more than two confirmed bookings, showing event ID, title, confirmed booking count, total tickets sold, and revenue from confirmed bookings. Keep identically titled events separate and sort by highest revenue first, then smallest event ID.

**Explanation:**  
The `WHERE` clause filters out cancelled bookings *before* any grouping occurs so only confirmed rows enter the aggregation. `GROUP BY e.id, e.title` creates one distinct group per event, keeping separate events that share the same title apart. `HAVING COUNT(b.id) > 2` then removes groups with two or fewer confirmed bookings after `COUNT` and `SUM` are evaluated. Finally, `ORDER BY revenue DESC, e.id ASC` ranks top-earning events first with `e.id` breaking ties.

---

## Key Features

- Normalized three-table PostgreSQL schema with explicit primary keys, foreign keys, defaults, and `CHECK` constraints
- Historical price integrity via `total_price` snapshots captured at booking time
- Practical implementation of `INNER JOIN`, `NOT EXISTS`, `WHERE`/`AND`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`
- Verified against the provided PostgreSQL sample dataset (`5` users, `7` events, `15` bookings)

---

## Viva Video

[SQL Assignment Viva Video](https://drive.google.com/file/d/11_0MsEjqCP-d5XlQheOaIlOf6nD4iK5k/view?usp=sharing)

---

## Conclusion

EventHive illustrates how an event ticketing platform can be cleanly modeled with three related PostgreSQL tables—enforcing real-world business rules while supporting reliable booking histories, availability filtering, and revenue reporting.
