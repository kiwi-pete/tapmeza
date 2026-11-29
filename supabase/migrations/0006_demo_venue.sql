-- 0006: the public demo venue, "Sunset Lounge Zanzibar".
--
-- "Try the demo venue" on the sign-in page makes every visitor a manager of this venue, so they can edit
-- or delete anything. These functions put it back:
--   demo_restore_menu()       zones, QR spots, categories, items, photos and prices, as shipped.
--                              Called by /api/auth/demo-register, so each visitor starts from a clean menu.
--   demo_regenerate_orders()  wipes the venue's orders and writes two weeks of realistic history,
--                              plus three live tickets for the Staff App.
--   demo_reset()              both of the above. pg_cron runs it nightly.
--   demo_tick()               keeps the Staff App board alive: moves the seeded live tickets along,
--                              brings in a new one now and then, and closes anything left open for an hour.
--                              pg_cron runs it every 3 minutes.
--
-- Everything is scoped to the one demo venue id below and does nothing if that venue does not exist
-- (a fresh local database). Menu photos are generated images in the public `tapmeza-menu` storage bucket.

create table if not exists public.demo_seeded_orders (
  order_id uuid primary key references public.orders(id) on delete cascade
);
alter table public.demo_seeded_orders enable row level security;
-- No policies: only the security-definer functions below read or write it.

create or replace function public.demo_restore_menu()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v constant uuid := 'a80e8634-c1fe-4e33-a09f-eb94a37a62e4';
  beach constant uuid := 'e0f67c42-29e5-47a7-a116-d620934dda45';
  roof constant uuid := '7fc6af3f-a614-4782-8a76-3f7f9cb1045b';
begin
  if not exists (select 1 from venues where id = v) then
    return;
  end if;

  update venues set name = 'Sunset Lounge Zanzibar', currency = 'TZS', timezone = 'Africa/Dar_es_Salaam', active = true
  where id = v;

  insert into zones (id, venue_id, name, sort)
  values (beach, v, 'Beach Club', 0), (roof, v, 'Rooftop Deck', 1)
  on conflict (id) do update set venue_id = excluded.venue_id, name = excluded.name, sort = excluded.sort;
  delete from zones where venue_id = v and id not in (beach, roof);

  -- QR spots. Existing ones keep their qr_token so printed codes keep working.
  create temp table if not exists demo_locs (id uuid, zone_id uuid, label text) on commit drop;
  truncate demo_locs;
  insert into demo_locs values
      ('ff279263-de64-4f32-bbcf-7292b6a57b82'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 1'),
      ('c5879823-5d18-4acc-8d09-51fd1e851560'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 2'),
      ('8eead50f-e5d0-51fb-9864-0fd6d9d3b060'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 3'),
      ('e325f883-fa27-5a97-b605-f12c29babc55'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 4'),
      ('b287b652-8b18-57af-885e-b7d27497b072'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 5'),
      ('0eb2d02b-f981-5b92-8831-d9ab8c095e65'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 6'),
      ('7911ffae-63dc-5f1d-ac64-4f46b0958fd1'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 7'),
      ('8aeaf123-eb93-5701-8031-7650787d65fd'::uuid, 'e0f67c42-29e5-47a7-a116-d620934dda45'::uuid, 'Beach Bed 8'),
      ('40b74c79-7ad8-4e0b-a981-e20099fd1fc8'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 10'),
      ('b6957574-e112-4d90-a7f6-cd3173ae393c'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 11'),
      ('51218c14-b838-5294-9686-9d2631819420'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 12'),
      ('1ef0e260-e63f-538d-a867-e806a483c0c5'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 13'),
      ('d1146ccd-7142-5b6c-aa9d-80b91c62bd3b'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 14'),
      ('c42eea59-aa73-5936-beeb-e3b32cade923'::uuid, '7fc6af3f-a614-4782-8a76-3f7f9cb1045b'::uuid, 'Rooftop Table 15');
  insert into locations (id, venue_id, zone_id, label, active)
  select id, v, zone_id, label, true from demo_locs
  on conflict (id) do update set venue_id = excluded.venue_id, zone_id = excluded.zone_id, label = excluded.label, active = true;
  delete from locations where venue_id = v and id not in (select id from demo_locs);

  create temp table if not exists demo_cats (id uuid, name text, sort int) on commit drop;
  truncate demo_cats;
  insert into demo_cats values
      ('1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Small Plates', 0),
      ('f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'From the Ocean', 1),
      ('ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Mains & Bowls', 2),
      ('3bebf699-87e8-5294-9fd3-8d286c063a6e'::uuid, 'Desserts', 3),
      ('75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Cocktails', 4),
      ('a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Juices & Soft Drinks', 5),
      ('65202ec3-4d5e-52ab-9c0a-de30b101f524'::uuid, 'Beer & Wine', 6);
  insert into menu_categories (id, venue_id, name, sort)
  select id, v, name, sort from demo_cats
  on conflict (id) do update set venue_id = excluded.venue_id, name = excluded.name, sort = excluded.sort;
  delete from menu_categories where venue_id = v and id not in (select id from demo_cats);

  -- Prices are integer senti (TSh x 100). zones: both | beach | roof.
  create temp table if not exists demo_items (id uuid, category_id uuid, name text, description text, price_minor int, image_url text, sort int, zones text) on commit drop;
  truncate demo_items;
  insert into demo_items values
      ('e19db3f3-1557-534d-bb19-e3a05f033f90'::uuid, '1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Zanzibar Samosas', 'Three crisp pastry triangles of spiced beef, lime wedge and tamarind dip.', 900000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/zanzibar_samosas.jpg', 0, 'both'),
      ('29363dae-e724-58b8-8963-835c2942982d'::uuid, '1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Coconut Calamari', 'Crumbed in toasted coconut, with pili pili mayo and lime.', 1600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/coconut_calamari.jpg', 1, 'both'),
      ('359946f8-3c05-52d7-9e0d-8c98514b90ab'::uuid, '1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Chilli Lime Prawns', 'Six tiger prawns flamed with garlic, chilli, lime and fresh coriander.', 2200000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/chilli_lime_prawns.jpg', 2, 'both'),
      ('a494fbb9-c658-5bed-8ca3-ce8e082950f7'::uuid, '1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Mishkaki Beef Skewers', 'Charcoal-grilled marinated beef with kachumbari salsa.', 1400000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/mishkaki_skewers.jpg', 3, 'both'),
      ('0976047b-74d3-5449-aafd-4f5f6687a45e'::uuid, '1b633943-86bb-5654-944e-4315d50b2d15'::uuid, 'Cassava Chips', 'Hand-cut, sea salt and chilli, with garlic aioli.', 800000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/cassava_chips.jpg', 4, 'both'),
      ('f7f9a742-5428-5313-b9ae-c76e8ab0d488'::uuid, 'f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'Swahili Fish Tacos', 'Two soft tacos, grilled snapper, avocado salsa and coconut lime crema.', 1800000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/swahili_fish_tacos.jpg', 0, 'both'),
      ('e057941b-dec5-5619-8d02-6625e94ca782'::uuid, 'f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'Zanzibar Octopus Curry', 'Tender octopus in coconut Swahili curry, with basmati rice.', 2400000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/zanzibar_octopus_curry.jpg', 1, 'both'),
      ('4e37ea77-b54d-511d-8723-5a5be7451378'::uuid, 'f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'Grilled Catch of the Day', 'Reef fish from Nungwi, Swahili spice rub, coconut rice and kachumbari.', 2800000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/catch_of_the_day.jpg', 2, 'both'),
      ('8cf92bb6-86b6-533b-a616-7b9cd02a3f63'::uuid, 'f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'Grilled Rock Lobster', 'Half lobster, garlic butter, fries and green salad.', 6500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/rock_lobster.jpg', 3, 'both'),
      ('35d39582-446d-5e7a-aae1-a0c6758e0a9e'::uuid, 'f904ca22-aeec-5553-aa6f-c2deac7b18e3'::uuid, 'Seafood Platter for Two', 'Lobster, prawns, calamari, octopus and catch of the day with two sides.', 9500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/seafood_platter.jpg', 4, 'roof'),
      ('e4552002-66d7-50fb-831e-7af049844dd9'::uuid, 'ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Swahili Chicken Biryani', 'Fragrant spiced rice, slow-cooked chicken, crispy onions and raita.', 2000000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/chicken_biryani.jpg', 0, 'both'),
      ('47f35038-2c60-571e-94c6-a18d2f8d72aa'::uuid, 'ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Beach Club Burger', '200g beef, cheddar, caramelised onion, house sauce and fries.', 2200000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/beach_club_burger.jpg', 1, 'both'),
      ('84f05225-b96a-5a90-8e6e-d17cca656f01'::uuid, 'ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Yellowfin Poke Bowl', 'Fresh local tuna, mango, avocado, edamame, sushi rice and sesame.', 2400000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/tuna_poke_bowl.jpg', 2, 'both'),
      ('ce87e890-9961-5f9e-ba29-04202a23f28a'::uuid, 'ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Coconut Bean Curry', 'Red kidney beans in coconut and spice, with chapati. Vegan.', 1500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/coconut_bean_curry.jpg', 3, 'both'),
      ('5059368b-9275-5704-a519-82a20757562e'::uuid, 'ae42f81c-cabf-5b20-ab4e-29403eb90bfa'::uuid, 'Beachfront Club Sandwich', 'Grilled chicken, bacon, egg, avocado and tomato, with fries.', 1850000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/club_sandwich.jpg', 4, 'beach'),
      ('a86f3777-982c-5e98-b744-be9ffd9fcdd5'::uuid, '3bebf699-87e8-5294-9fd3-8d286c063a6e'::uuid, 'Chocolate Cardamom Fondant', 'Warm molten centre, vanilla ice cream.', 1200000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/chocolate_fondant.jpg', 0, 'both'),
      ('a25ff467-9c2c-56cf-be28-bdbbb60f1770'::uuid, '3bebf699-87e8-5294-9fd3-8d286c063a6e'::uuid, 'Coconut Panna Cotta', 'Silky coconut cream with passion fruit.', 1000000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/coconut_panna_cotta.jpg', 1, 'both'),
      ('5380ef19-48f8-5654-97d6-41c78d1a6059'::uuid, '3bebf699-87e8-5294-9fd3-8d286c063a6e'::uuid, 'Tropical Fruit Platter', 'Mango, pineapple, papaya, passion fruit and watermelon.', 1200000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/tropical_fruit_platter.jpg', 2, 'both'),
      ('411297bc-70e2-56ad-97d7-67369007506c'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Mango Chili Mojito', 'White rum, fresh mango, mint, lime, soda and a touch of red chilli.', 1500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/mango_chili_mojito.jpg', 0, 'both'),
      ('04385b97-5c88-57e2-a184-fe56a5c92216'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Stone Town Old Fashioned', 'Bourbon, vanilla, local cloves and orange peel.', 1700000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/stone_town_old_fashioned.jpg', 1, 'both'),
      ('93f41e05-5afe-5a90-a87a-f54dd1b8bfd4'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Dawa', 'Vodka, honey, lime and crushed ice. The East African classic.', 1400000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/dawa.jpg', 2, 'both'),
      ('0fefdc5e-6c16-5f1b-8d47-bb66766822e9'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Passion Fruit Margarita', 'Tequila, passion fruit, lime and a salted rim.', 1600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/passion_margarita.jpg', 3, 'both'),
      ('052a2e86-24f9-55d3-a4a5-35430fb4bc68'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Spice Island Espresso Martini', 'Vodka, local coffee and a hint of cinnamon.', 1600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/spice_espresso_martini.jpg', 4, 'both'),
      ('6bd9b583-37c7-5af3-9088-5e315946dbd3'::uuid, '75bcf494-49a7-557f-82bb-545ca6500c7a'::uuid, 'Sunset Spritz', 'Aperitivo, prosecco, soda and orange.', 1500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/sunset_spritz.jpg', 5, 'both'),
      ('7980c646-111c-5068-9c9f-3fb2235d2b2e'::uuid, 'a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Madafu', 'Chilled fresh coconut, opened to order.', 800000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/madafu.jpg', 0, 'both'),
      ('b8c294cb-9208-5c93-8862-60f1e83acf2d'::uuid, 'a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Fresh Passion Fruit Juice', 'Pressed to order, served over ice.', 700000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/passion_juice.jpg', 1, 'both'),
      ('42002f13-7804-58c8-9736-bd961c778499'::uuid, 'a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Mango Lassi', 'Ripe mango, yoghurt and cardamom.', 800000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/mango_lassi.jpg', 2, 'both'),
      ('39a54f12-adee-58ab-9423-b6bb6d19a27d'::uuid, 'a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Ginger Lemonade', 'Fresh ginger, lime, mint and soda.', 600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/ginger_lemonade.jpg', 3, 'both'),
      ('8b86aa37-1a3c-5602-9280-fbfce0ff9665'::uuid, 'a139e73a-7899-5d30-8d4a-eb09aa4ec639'::uuid, 'Iced Spice Tea', 'Zanzibar black tea with cinnamon, clove and lemongrass.', 600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/iced_spice_tea.jpg', 4, 'both'),
      ('abbdb675-d339-50ab-9900-28f78d1fec45'::uuid, '65202ec3-4d5e-52ab-9c0a-de30b101f524'::uuid, 'Kilimanjaro Lager', 'Ice-cold Tanzanian lager, 500ml.', 700000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/local_lager.jpg', 0, 'both'),
      ('737bb69a-6207-597c-bb94-ba6ac362b2c3'::uuid, '65202ec3-4d5e-52ab-9c0a-de30b101f524'::uuid, 'Sauvignon Blanc', 'South African, by the glass.', 1400000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/sauvignon_blanc.jpg', 1, 'both'),
      ('fd44de78-5118-5c0c-a3c0-5d072138a196'::uuid, '65202ec3-4d5e-52ab-9c0a-de30b101f524'::uuid, 'Rosé', 'Dry Provence-style rosé, by the glass.', 1500000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/rose_glass.jpg', 2, 'both'),
      ('a0adf64b-cee4-50dc-a57d-913c6dd7557f'::uuid, '65202ec3-4d5e-52ab-9c0a-de30b101f524'::uuid, 'Prosecco', 'Italian, by the glass.', 1600000, 'https://fzkzhnjqdtxxfctaqikp.supabase.co/storage/v1/object/public/tapmeza-menu/demo/prosecco.jpg', 3, 'both');
  insert into menu_items (id, venue_id, category_id, name, description, price_minor, image_url, available, available_from, available_until, sort)
  select id, v, category_id, name, description, price_minor, image_url, true, null, null, sort from demo_items
  on conflict (id) do update set
    venue_id = excluded.venue_id, category_id = excluded.category_id, name = excluded.name,
    description = excluded.description, price_minor = excluded.price_minor, image_url = excluded.image_url,
    available = true, available_from = null, available_until = null, sort = excluded.sort;
  delete from menu_items where venue_id = v and id not in (select id from demo_items);

  delete from menu_item_zones where menu_item_id in (select id from demo_items);
  insert into menu_item_zones (menu_item_id, zone_id)
  select id, beach from demo_items where zones in ('both', 'beach')
  union all
  select id, roof from demo_items where zones in ('both', 'roof');
end;
$$;

-- One realistic order: weighted items the spot's zone actually offers, server-style total, and a
-- lifecycle in order_events. `final_status` is where it ends up; `placed_at` is when the guest ordered.
create or replace function public.demo_insert_order(placed_at timestamptz, final_status text, seeded boolean default false)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v constant uuid := 'a80e8634-c1fe-4e33-a09f-eb94a37a62e4';
  notes constant text[] := array[
    'No chilli please', 'Extra ice', 'Can we have it with the mains?', 'Birthday! Candle on the dessert please',
    'Nut allergy', 'Two straws please', 'Sauce on the side', 'Well done please', 'Less sugar', 'Bring the bill with it please'];
  loc record;
  new_order_id uuid;
  line_count int;
  total int;
  t_prep timestamptz;
  t_ready timestamptz;
  t_done timestamptz;
begin
  select l.id, l.zone_id into loc from locations l where l.venue_id = v and l.active order by random() limit 1;
  if loc.id is null then
    return null;
  end if;

  line_count := 1 + floor(power(random(), 1.6) * 4)::int;

  create temp table if not exists demo_lines (menu_item_id uuid, name text, price int, qty int) on commit drop;
  truncate demo_lines;
  insert into demo_lines
  select mi.id, mi.name, mi.price_minor,
         1 + (random() < 0.28)::int + (c.name in ('Cocktails', 'Beer & Wine', 'Juices & Soft Drinks') and random() < 0.15)::int
  from menu_items mi
  join menu_categories c on c.id = mi.category_id
  join menu_item_zones z on z.menu_item_id = mi.id and z.zone_id = loc.zone_id
  where mi.venue_id = v and mi.available
  order by -ln(1 - random()) / case c.name
    when 'Cocktails' then 4.0 when 'Juices & Soft Drinks' then 3.0 when 'Beer & Wine' then 3.0
    when 'Small Plates' then 2.5 when 'From the Ocean' then 2.0 when 'Mains & Bowls' then 2.5 else 1.0 end
  limit line_count;

  select coalesce(sum(price * qty), 0) into total from demo_lines;
  if total = 0 then
    return null;
  end if;

  insert into orders (venue_id, location_id, status, currency, total_minor, guest_note, settlement, created_at)
  values (v, loc.id, final_status, 'TZS', total,
          case when random() < 0.12 then notes[1 + floor(random() * array_length(notes, 1))::int] end,
          'pay_at_venue', placed_at)
  returning id into new_order_id;

  insert into order_items (order_id, menu_item_id, name_snapshot, unit_price_minor_snapshot, qty, created_at)
  select new_order_id, menu_item_id, name, price, qty, placed_at from demo_lines;

  -- The insert trigger logged one event with the final status at placed_at. Rewrite this freshly made
  -- history so it reads as the real lifecycle a venue would have produced.
  update order_events set status = 'received' where order_events.order_id = new_order_id;

  t_prep := placed_at + make_interval(secs => 40 + random() * 140);
  t_ready := t_prep + make_interval(secs => 240 + random() * 660);
  t_done := t_ready + make_interval(secs => 60 + random() * 240);

  if final_status = 'cancelled' then
    insert into order_events (order_id, status, actor, at) values (new_order_id, 'cancelled', null, t_prep);
  else
    if final_status in ('preparing', 'ready', 'delivered') then
      insert into order_events (order_id, status, actor, at) values (new_order_id, 'preparing', null, t_prep);
    end if;
    if final_status in ('ready', 'delivered') then
      insert into order_events (order_id, status, actor, at) values (new_order_id, 'ready', null, t_ready);
    end if;
    if final_status = 'delivered' then
      insert into order_events (order_id, status, actor, at) values (new_order_id, 'delivered', null, t_done);
    end if;
  end if;

  if seeded then
    insert into demo_seeded_orders (order_id) values (new_order_id) on conflict do nothing;
  end if;

  return new_order_id;
end;
$$;

create or replace function public.demo_regenerate_orders()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v constant uuid := 'a80e8634-c1fe-4e33-a09f-eb94a37a62e4';
  tz constant text := 'Africa/Dar_es_Salaam';
  today date;
  d_day date;
  n int;
  i int;
  r float8;
  hours float8;
  placed timestamptz;
begin
  if not exists (select 1 from venues where id = v) then
    return;
  end if;

  delete from orders where venue_id = v;
  today := (now() at time zone tz)::date;

  for d in reverse 13..0 loop
    d_day := today - d;
    n := 38 + floor(random() * 22)::int + case when extract(isodow from d_day) >= 5 then 14 else 0 end;
    for i in 1..n loop
      r := random();
      hours := case
        when r < 0.12 then 10 + random() * 1.5
        when r < 0.50 then 12 + random() * 3
        when r < 0.62 then 15 + random() * 2
        else 17 + random() * 5
      end;
      placed := (d_day + make_interval(secs => hours * 3600)) at time zone tz;
      continue when placed > now() - interval '20 minutes';
      perform demo_insert_order(placed, case when random() < 0.035 then 'cancelled' else 'delivered' end);
    end loop;
  end loop;

  -- Live tickets for the Staff App: one per column.
  perform demo_insert_order(now() - interval '9 minutes', 'ready', true);
  perform demo_insert_order(now() - interval '5 minutes', 'preparing', true);
  perform demo_insert_order(now() - interval '1 minute', 'received', true);
end;
$$;

create or replace function public.demo_reset()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform demo_restore_menu();
  perform demo_regenerate_orders();
end;
$$;

create or replace function public.demo_tick()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v constant uuid := 'a80e8634-c1fe-4e33-a09f-eb94a37a62e4';
begin
  if not exists (select 1 from venues where id = v) then
    return;
  end if;

  -- Seeded tickets move along like a real kitchen would. Guests' own orders are left for whoever is demoing.
  update orders o
  set status = case o.status when 'received' then 'preparing' when 'preparing' then 'ready' else 'delivered' end
  from demo_seeded_orders s
  where s.order_id = o.id
    and o.venue_id = v
    and o.status in ('received', 'preparing', 'ready')
    and (select max(e.at) from order_events e where e.order_id = o.id) < now() - case o.status
      when 'received' then interval '3 minutes'
      when 'preparing' then interval '8 minutes'
      else interval '5 minutes' end;

  -- Nothing stays open on the board for more than an hour.
  update orders set status = 'delivered'
  where venue_id = v and status in ('received', 'preparing', 'ready') and created_at < now() - interval '60 minutes';

  -- A new guest order every so often, so the board is never empty.
  if (select count(*) from orders where venue_id = v and status in ('received', 'preparing', 'ready')) < 3
     and not exists (
       select 1 from orders o join demo_seeded_orders s on s.order_id = o.id
       where o.venue_id = v and o.created_at > now() - interval '6 minutes')
  then
    perform demo_insert_order(now(), 'received', true);
  end if;
end;
$$;

revoke all on function public.demo_restore_menu() from public, anon, authenticated;
revoke all on function public.demo_insert_order(timestamptz, text, boolean) from public, anon, authenticated;
revoke all on function public.demo_regenerate_orders() from public, anon, authenticated;
revoke all on function public.demo_reset() from public, anon, authenticated;
revoke all on function public.demo_tick() from public, anon, authenticated;
grant execute on function public.demo_restore_menu() to service_role;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule(jobid) from cron.job where jobname in ('tapmeza-demo-reset', 'tapmeza-demo-tick');
    -- 00:30 UTC is 03:30 in Zanzibar.
    perform cron.schedule('tapmeza-demo-reset', '30 0 * * *', 'select public.demo_reset()');
    perform cron.schedule('tapmeza-demo-tick', '*/3 * * * *', 'select public.demo_tick()');
  end if;
end;
$$;

select public.demo_reset();
