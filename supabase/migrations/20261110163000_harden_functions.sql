-- Advisor fixes after the first push: pin the search path of the two trigger helpers, and stop the sign-up trigger
-- function from being callable over the API (it only runs as the trigger on auth.users).
-- public_listings stays a security definer view on purpose: it is how anon reads listings without plate or VIN.
alter function public.set_updated_at() set search_path = public;
alter function public.profiles_guard() set search_path = public;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
