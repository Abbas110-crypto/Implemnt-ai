alter table public.call_logs
  add column if not exists transcript_review_status text not null default 'pending_review'
    check (transcript_review_status in ('pending_review', 'approved', 'rejected')),
  add column if not exists transcript_reviewed_at timestamptz;

-- A changed transcript must be reviewed again before it can be sent.
create or replace function public.reset_transcript_review_on_change()
returns trigger language plpgsql as $$
begin
  if new.notes is distinct from old.notes then
    new.transcript_review_status := 'pending_review';
    new.transcript_reviewed_at := null;
  end if;
  return new;
end;
$$;

drop trigger if exists reset_transcript_review_before_update on public.call_logs;
create trigger reset_transcript_review_before_update
  before update of notes on public.call_logs
  for each row execute function public.reset_transcript_review_on_change();
