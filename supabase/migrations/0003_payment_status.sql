-- Order statuses for online payment (Midtrans). Run on its own, before
-- 0004: a new enum value can't be used in the transaction that adds it.
alter type public.order_status add value if not exists 'awaiting_payment' before 'pending';
alter type public.order_status add value if not exists 'cancelled';
