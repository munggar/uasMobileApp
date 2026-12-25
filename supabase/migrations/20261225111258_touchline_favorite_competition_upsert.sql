drop policy if exists "Users can update own favorite competitions" on public.favorite_competitions;
create policy "Users can update own favorite competitions"
  on public.favorite_competitions for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

grant update on public.favorite_competitions to authenticated;
