-- SMS attempt ledger: challenge_id must accept both OTP challenge ids and the
-- "unattributed" marker the gateway writes when a send has no challenge.
-- The column was created as uuid in 0022, so every OTP send failed with
-- "invalid input syntax for type uuid: unattributed" and the auth route
-- returned 500 after the SMS provider had already accepted the message.
-- Text keeps the same values, index and lookups; no data is lost.

alter table public.oppa_sms_delivery_attempts
  alter column challenge_id type text;
