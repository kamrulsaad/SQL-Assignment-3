-- EventHive queries.sql
-- Database: PostgreSQL
-- Tables: users, events, bookings

-- Query 1
-- Getting all bookings with user name and event title (including cancelled ones)
SELECT
  b.id AS booking_id,
  u.name AS attendee_name,
  e.id AS event_id,
  e.title AS event_title,
  b.tickets_booked AS tickets_booked,
  b.total_price AS total_price,
  b.status AS status
FROM
  bookings AS b
  INNER JOIN events AS e ON e.id = b.event_id
  INNER JOIN users AS u ON u.id = b.attendee_id
ORDER BY
  b.id ASC;

-- Query 2
-- Finding events that nobody has booked yet
-- Even cancelled bookings count, so they won't show up
SELECT
  e.id AS event_id,
  e.title AS title,
  e.category AS category
FROM
  events AS e
WHERE
  NOT EXISTS (
    SELECT
      1
    FROM
      bookings AS b
    WHERE
      b.event_id = e.id
  )
ORDER BY
  e.id ASC;

-- Query 3
-- Tech events with open seats starting from Feb 1, 2027 9am (+06)
-- Sorted by date, then id
SELECT
  e.id AS event_id,
  e.title AS title,
  e.available_seats AS available_seats,
  e.price AS price
FROM
  events AS e
WHERE
  e.category = 'tech'
  AND e.available_seats > 0
  AND e.date >= DATE('2027-02-01 09:00:00+06')
ORDER BY
  e.date ASC,
  e.id ASC;

-- Query 4
-- Events with more than 2 confirmed bookings, total tickets, and total revenue
-- Grouping by id and title so same-named events stay separate
SELECT
  e.id AS event_id,
  e.title AS title,
  COUNT(b.id) AS confirmed_bookings,
  SUM(b.tickets_booked) AS tickets_sold,
  SUM(b.total_price) AS revenue
FROM
  events AS e
  INNER JOIN bookings AS b ON b.event_id = e.id
WHERE
  b.status = 'confirmed'
GROUP BY
  e.id,
  e.title
HAVING
  COUNT(b.id) > 2
ORDER BY
  revenue DESC,
  e.id ASC;
