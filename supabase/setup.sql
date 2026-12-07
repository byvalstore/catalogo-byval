-- =====================================================================
-- CATÁLOGO BY VAL · Configuración de Supabase
-- 1) Cambia el correo de la línea de abajo por el tuyo (el que usarás para entrar al panel)
-- 2) Pega TODO este texto en Supabase > SQL Editor > New query y toca "Run"
-- =====================================================================

create table if not exists public.admins (email text primary key);
insert into public.admins (email) values (lower('TU_CORREO@gmail.com')) on conflict do nothing;

-- ¿El usuario que inició sesión es administrador?
create or replace function public.es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where email = lower(auth.jwt() ->> 'email'));
$$;

alter table public.admins enable row level security;
drop policy if exists "admins se ven a si mismos" on public.admins;
create policy "admins se ven a si mismos" on public.admins for select to authenticated
  using (email = lower(auth.jwt() ->> 'email'));

-- Prendas del catálogo
create table if not exists public.productos (
  id         bigint generated always as identity primary key,
  nombre     text not null unique,                 -- ej: Sweater Polka Blue
  categoria  text not null check (categoria in ('navidad','sweaters','cardigans','chalecos')),
  referencia text not null,                        -- agrupa los colores, ej: Sweater Polka
  titulo     text,                                 -- nombre a mostrar de la referencia (opcional)
  color      text,
  hex        text default '#cccccc',
  precio     integer not null check (precio >= 0),
  agotado    boolean not null default false,
  link       text,                                 -- link de compra en la web (vacío = WhatsApp)
  foto       text not null,
  orden      integer not null default 0,
  creado     timestamptz not null default now()
);

alter table public.productos enable row level security;
drop policy if exists "todos ven el catalogo" on public.productos;
create policy "todos ven el catalogo" on public.productos for select using (true);
drop policy if exists "admin crea" on public.productos;
create policy "admin crea" on public.productos for insert to authenticated with check (public.es_admin());
drop policy if exists "admin edita" on public.productos;
create policy "admin edita" on public.productos for update to authenticated using (public.es_admin()) with check (public.es_admin());
drop policy if exists "admin borra" on public.productos;
create policy "admin borra" on public.productos for delete to authenticated using (public.es_admin());

-- Carpeta pública para las fotos nuevas
insert into storage.buckets (id, name, public) values ('fotos', 'fotos', true) on conflict (id) do nothing;
drop policy if exists "admin sube fotos" on storage.objects;
create policy "admin sube fotos" on storage.objects for insert to authenticated with check (bucket_id = 'fotos' and public.es_admin());
drop policy if exists "admin cambia fotos" on storage.objects;
create policy "admin cambia fotos" on storage.objects for update to authenticated using (bucket_id = 'fotos' and public.es_admin());
drop policy if exists "admin borra fotos" on storage.objects;
create policy "admin borra fotos" on storage.objects for delete to authenticated using (bucket_id = 'fotos' and public.es_admin());

-- Prendas actuales (solo se cargan si la tabla está vacía)
insert into public.productos (nombre, categoria, referencia, titulo, color, hex, precio, agotado, link, foto, orden)
select * from (values
('Chaleco Print Blue', 'chalecos', 'Chaleco Print', null, 'Blue', '#7da7d9', 74900, false, 'https://byvalstore.com/product/chaleco-print/', 'img/p02-00.jpg', 10),
('Chaleco Print Rosé', 'chalecos', 'Chaleco Print', null, 'Rosé', '#f2b6c6', 74900, false, 'https://byvalstore.com/product/chaleco-print/', 'img/p02-01.jpg', 20),
('Chaleco Print Nude', 'chalecos', 'Chaleco Print', null, 'Nude', '#e8c9b0', 74900, false, 'https://byvalstore.com/product/chaleco-print/', 'img/p02-02.jpg', 30),
('T-shirt Lines Navy', 'chalecos', 'T-shirt Lines', null, 'Navy', '#1f2a4d', 74900, false, 'https://byvalstore.com/product/chaleco-print-3-2/', 'img/p02-10.jpg', 40),
('T-shirt Lines Blue', 'chalecos', 'T-shirt Lines', null, 'Blue', '#7da7d9', 74900, false, 'https://byvalstore.com/product/chaleco-print-3-2/', 'img/p02-11.jpg', 50),
('T-shirt Lines Rosé', 'chalecos', 'T-shirt Lines', null, 'Rosé', '#f2b6c6', 74900, false, 'https://byvalstore.com/product/chaleco-print-3-2/', 'img/p02-12.jpg', 60),
('Chaleco Polo Navy', 'chalecos', 'Chaleco Polo', null, 'Navy', '#1f2a4d', 79900, true, null, 'img/p03-00.jpg', 70),
('Chaleco Polo Vino', 'chalecos', 'Chaleco Polo', null, 'Vino', '#6d1a2a', 79900, true, null, 'img/p03-01.jpg', 80),
('Chaleco Polo Blue', 'chalecos', 'Chaleco Polo', null, 'Blue', '#7da7d9', 79900, true, null, 'img/p03-02.jpg', 90),
('Chaleco Rosé Print', 'chalecos', 'Chaleco Print 2', 'Chaleco Print', 'Rosé', '#f2b6c6', 79900, false, 'https://byvalstore.com/product/chaleco-print-rose/', 'img/p03-10.jpg', 100),
('Chaleco Nude Print', 'chalecos', 'Chaleco Print 2', 'Chaleco Print', 'Nude', '#e8c9b0', 79900, false, 'https://byvalstore.com/product/chaleco-nude-print/', 'img/p03-11.jpg', 110),
('Chaleco Brown Print', 'chalecos', 'Chaleco Print 2', 'Chaleco Print', 'Brown', '#6b4a3a', 79900, false, 'https://byvalstore.com/product/chaleco-print-brown/', 'img/p03-12.jpg', 120),
('T-shirt Rosé Print', 'chalecos', 'T-shirt Print', null, 'Rosé', '#f2b6c6', 79900, true, null, 'img/p04-00.jpg', 130),
('T-shirt Fucsia Print', 'chalecos', 'T-shirt Print', null, 'Fucsia', '#e0338a', 79900, true, 'https://byvalstore.com/product/cardigan-yellow-pop/', 'img/p04-01.jpg', 140),
('T-shirt Brown Print', 'chalecos', 'T-shirt Print', null, 'Brown', '#6b4a3a', 79900, true, null, 'img/p04-02.jpg', 150),
('Chaleco Duo Fucsia', 'chalecos', 'Chaleco Duo', null, 'Fucsia', '#e0338a', 84900, false, null, 'img/p04-10.jpg', 160),
('Chaleco Duo Rosé', 'chalecos', 'Chaleco Duo', null, 'Rosé', '#f2b6c6', 84900, false, null, 'img/p04-11.jpg', 170),
('Chaleco Duo Brown', 'chalecos', 'Chaleco Duo', null, 'Brown', '#6b4a3a', 84900, false, null, 'img/p04-12.jpg', 180),
('Sweater Lila Pop', 'sweaters', 'Sweater Lila Pop', null, null, '#dca98c', 84900, false, 'https://byvalstore.com/product/sweater-lila-pop-copia/', 'img/p05-00.jpg', 190),
('Sweater Polo Rayado Vino', 'sweaters', 'Sweater Polo Rayado', null, 'Vino', '#6d1a2a', 89900, false, 'https://byvalstore.com/product/chaleco-print-2/', 'img/p05-01.jpg', 200),
('Sweater Polo Rayado Blue', 'sweaters', 'Sweater Polo Rayado', null, 'Blue', '#7da7d9', 89900, false, 'https://byvalstore.com/product/chaleco-print-2/', 'img/p05-02.jpg', 210),
('Sweater Polo Rayado Yellow', 'sweaters', 'Sweater Polo Rayado', null, 'Yellow', '#f2cf4a', 89900, false, 'https://byvalstore.com/product/chaleco-print-2/', 'img/p05-10.jpg', 220),
('Sweater Polo Rayado Rosé', 'sweaters', 'Sweater Polo Rayado', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/chaleco-print-2/', 'img/p05-11.jpg', 230),
('Sweater Christmas Red', 'navidad', 'Sweater Christmas', null, 'Red', '#c4161c', 89900, false, 'https://byvalstore.com/product/sweater-christmas-red/', 'img/p06-00.jpg', 240),
('Sweater Christmas Navy', 'navidad', 'Sweater Christmas', null, 'Navy', '#1f2a4d', 89900, false, 'https://byvalstore.com/product/sweater-christmas-navy/', 'img/p06-01.jpg', 250),
('Sweater Christmas Latte', 'navidad', 'Sweater Christmas', null, 'Latte', '#c9a98a', 89900, false, 'https://byvalstore.com/product/sweater-christmas-latte/', 'img/p06-02.jpg', 260),
('Sweater Polo Rosé', 'sweaters', 'Sweater Polo', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/sweater-polo-rose/', 'img/p06-10.jpg', 270),
('Sweater Polo Vino', 'sweaters', 'Sweater Polo', null, 'Vino', '#6d1a2a', 89900, false, 'https://byvalstore.com/product/sweater-polo-vino/', 'img/p06-11.jpg', 280),
('Sweater Polo Navy', 'sweaters', 'Sweater Polo', null, 'Navy', '#1f2a4d', 89900, false, 'https://byvalstore.com/product/sweater-polo-navy/', 'img/p06-12.jpg', 290),
('Sweater Marquesa Vino', 'sweaters', 'Sweater Marquesa', null, 'Vino', '#6d1a2a', 89900, false, 'https://byvalstore.com/product/sweater-marquesa-vino/', 'img/p07-00.jpg', 300),
('Sweater Marquesa Brown', 'sweaters', 'Sweater Marquesa', null, 'Brown', '#6b4a3a', 89900, true, 'https://byvalstore.com/product/sweater-marquesa-brown/', 'img/p07-01.jpg', 310),
('Sweater Marquesa Green', 'sweaters', 'Sweater Marquesa', null, 'Green', '#6f8f3a', 89900, false, 'https://byvalstore.com/product/sweater-marquesa-green/', 'img/p07-02.jpg', 320),
('Sweater Marquesa Yellow', 'sweaters', 'Sweater Marquesa', null, 'Yellow', '#f2cf4a', 89900, false, 'https://byvalstore.com/product/sweater-marquesa-yellow/', 'img/p07-10.jpg', 330),
('Sweater Marquesa Rose', 'sweaters', 'Sweater Marquesa', null, 'Rose', '#f2b6c6', 89900, true, 'https://byvalstore.com/product/sweater-marquesa-rosa/', 'img/p07-11.jpg', 340),
('Sweater Marquesa Red', 'sweaters', 'Sweater Marquesa', null, 'Red', '#c4161c', 89900, true, 'https://byvalstore.com/product/sweater-marquesa-red/', 'img/p07-12.jpg', 350),
('Sweater Sábana Yellow', 'sweaters', 'Sweater Sábana', null, 'Yellow', '#f2cf4a', 89900, false, null, 'img/p08-00.jpg', 360),
('Sweater Sábana Green', 'sweaters', 'Sweater Sábana', null, 'Green', '#6f8f3a', 89900, false, null, 'img/p08-01.jpg', 370),
('Sweater Sábana Cherry', 'sweaters', 'Sweater Sábana', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/sweater-sabana-cherry/', 'img/p08-02.jpg', 380),
('Sweater Sábana Blue', 'sweaters', 'Sweater Sábana', null, 'Blue', '#7da7d9', 89900, false, 'https://byvalstore.com/product/sweater-sabana-blue/', 'img/p08-10.jpg', 390),
('Sweater Sábana Magenta', 'sweaters', 'Sweater Sábana', null, 'Magenta', '#c2187e', 89900, false, 'https://byvalstore.com/product/sweater-sabana-magenta/', 'img/p08-11.jpg', 400),
('Sweater Sábana Vino', 'sweaters', 'Sweater Sábana', null, 'Vino', '#6d1a2a', 89900, false, null, 'img/p08-12.jpg', 410),
('Sweater Soho Vino', 'sweaters', 'Sweater Soho', null, 'Vino', '#6d1a2a', 89900, true, 'https://byvalstore.com/product/sweater-soho-vino/', 'img/p09-00.jpg', 420),
('Sweater Soho Brown', 'sweaters', 'Sweater Soho', null, 'Brown', '#6b4a3a', 89900, true, 'https://byvalstore.com/product/sweater-soho-brown/', 'img/p09-01.jpg', 430),
('Sweater Soho Cherry', 'sweaters', 'Sweater Soho', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/sweater-soho-cherry/', 'img/p09-02.jpg', 440),
('Sweater Soho White', 'sweaters', 'Sweater Soho', null, 'White', '#f4f1ec', 89900, true, 'https://byvalstore.com/product/sweater-soho-white/', 'img/p09-10.jpg', 450),
('Sweater Soho Blue', 'sweaters', 'Sweater Soho', null, 'Blue', '#7da7d9', 89900, false, 'https://byvalstore.com/product/sweater-soho-blue/', 'img/p09-11.jpg', 460),
('Sweater Soho Red', 'sweaters', 'Sweater Soho', null, 'Red', '#c4161c', 89900, false, null, 'img/p09-12.jpg', 470),
('Sweater Polka Blue', 'sweaters', 'Sweater Polka', null, 'Blue', '#7da7d9', 89900, false, 'https://byvalstore.com/product/sweater-polka/', 'img/p10-00.jpg', 480),
('Sweater Polka Fucsia', 'sweaters', 'Sweater Polka', null, 'Fucsia', '#e0338a', 89900, false, 'https://byvalstore.com/product/sweater-polka/', 'img/p10-01.jpg', 490),
('Sweater Polka Yellow', 'sweaters', 'Sweater Polka', null, 'Yellow', '#f2cf4a', 89900, false, 'https://byvalstore.com/product/sweater-polka/', 'img/p10-02.jpg', 500),
('Sweater Polka Cherry', 'sweaters', 'Sweater Polka', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/sweater-polka/', 'img/p10-10.jpg', 510),
('Sweater Polka Rosé', 'sweaters', 'Sweater Polka', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/sweater-polka/', 'img/p10-11.jpg', 520),
('Sweater Polka Vino', 'sweaters', 'Sweater Polka', null, 'Vino', '#6d1a2a', 89900, false, 'https://byvalstore.com/product/sweater-polka-vino/', 'img/p10-12.jpg', 530),
('Sweater Polo Brown', 'sweaters', 'Sweater Polo', null, 'Brown', '#6b4a3a', 89900, true, 'https://byvalstore.com/product/sweater-polo-brown/', 'img/p11-00.jpg', 540),
('Sweater Rugby Yellow', 'sweaters', 'Sweater Rugby', null, 'Yellow', '#f2cf4a', 89900, true, 'https://byvalstore.com/product/sweater-rugby-yellow/', 'img/p11-01.jpg', 550),
('Sweater Rugby Rosé', 'sweaters', 'Sweater Rugby', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/sweater-rugby-rose/', 'img/p11-02.jpg', 560),
('Sweater Rugby Cherry', 'sweaters', 'Sweater Rugby', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/sweater-rugby-cherry/', 'img/p11-10.jpg', 570),
('Sweater Rugby Fucsia', 'sweaters', 'Sweater Rugby', null, 'Fucsia', '#e0338a', 89900, false, 'https://byvalstore.com/product/sweater-rugby-fucsia/', 'img/p11-11.jpg', 580),
('Sweater Milano Vino', 'sweaters', 'Sweater Milano', null, 'Vino', '#6d1a2a', 89900, true, 'https://byvalstore.com/product/sweater-milano-vino/', 'img/p11-12.jpg', 590),
('Sweater Milano Berry', 'sweaters', 'Sweater Milano', null, 'Berry', '#8e2a52', 89900, false, 'https://byvalstore.com/product/sweater-milano-berry/', 'img/p12-00.jpg', 600),
('Sweater Milano Cherry', 'sweaters', 'Sweater Milano', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/sweater-milano-cherry/', 'img/p12-01.jpg', 610),
('Sweater Milano Chelsea', 'sweaters', 'Sweater Milano', null, 'Chelsea', '#403732', 89900, true, 'https://byvalstore.com/product/sweater-milano-chelsea/', 'img/p12-02.jpg', 620),
('Sweater Milano Oliva', 'sweaters', 'Sweater Milano', null, 'Oliva', '#5f6339', 89900, false, 'https://byvalstore.com/product/sweater-milano-oliva/', 'img/p12-10.jpg', 630),
('Sweater Milano Butter', 'sweaters', 'Sweater Milano', null, 'Butter', '#f6e3a1', 89900, true, 'https://byvalstore.com/product/sweater-milano-sunny/', 'img/p12-11.jpg', 640),
('Sweater Fiorella Candy', 'sweaters', 'Sweater Fiorella', null, 'Candy', '#f7a8c8', 94900, false, 'https://byvalstore.com/product/sweater-fiorella-candy/', 'img/p12-12.jpg', 650),
('Sweater Fiorella Butter', 'sweaters', 'Sweater Fiorella', null, 'Butter', '#f6e3a1', 94900, true, 'https://byvalstore.com/product/sweater-fiorella-yellow-2/', 'img/p13-00.jpg', 660),
('Sweater Fiorella Chelsea', 'sweaters', 'Sweater Fiorella', null, 'Chelsea', '#272020', 94900, true, null, 'img/p13-01.jpg', 670),
('Sweater Fiorella Vino', 'sweaters', 'Sweater Fiorella', null, 'Vino', '#6d1a2a', 94900, false, 'https://byvalstore.com/product/sweater-fiorella-vino/', 'img/p13-02.jpg', 680),
('Sweater Fiorella Cherry', 'sweaters', 'Sweater Fiorella', null, 'Cherry', '#b3123a', 94900, false, 'https://byvalstore.com/product/sweater-fiorella-cherry/', 'img/p13-10.jpg', 690),
('Sweater Fiorella Mocca', 'sweaters', 'Sweater Fiorella', null, 'Mocca', '#7b5a46', 94900, false, 'https://byvalstore.com/product/sweater-fiorella-mocca/', 'img/p13-11.jpg', 700),
('Sweater Fiorella Bear', 'sweaters', 'Sweater Fiorella', null, 'Bear', '#8b5e3c', 94900, false, 'https://byvalstore.com/product/producto/', 'img/p13-12.jpg', 710),
('Cardigan Polka Brown', 'cardigans', 'Cardigan Polka', null, 'Brown', '#6b4a3a', 89900, false, 'https://byvalstore.com/product/cardigan-polka-brown/', 'img/p14-00.jpg', 720),
('Cardigan Polka Fucsia', 'cardigans', 'Cardigan Polka', null, 'Fucsia', '#e0338a', 89900, false, null, 'img/p14-01.jpg', 730),
('Cardigan Polka Navy', 'cardigans', 'Cardigan Polka', null, 'Navy', '#1f2a4d', 89900, false, null, 'img/p14-02.jpg', 740),
('Cardigan Polka Rosé', 'cardigans', 'Cardigan Polka', null, 'Rosé', '#f2b6c6', 89900, false, null, 'img/p14-10.jpg', 750),
('Cardigan Rombos Orange', 'cardigans', 'Cardigan Rombos', null, 'Orange', '#f08a3c', 89900, false, null, 'img/p14-11.jpg', 760),
('Cardigan Rombos Vino', 'cardigans', 'Cardigan Rombos', null, 'Vino', '#6d1a2a', 89900, false, null, 'img/p14-12.jpg', 770),
('Cardigan Sweet Mocca', 'cardigans', 'Cardigan Sweet', null, 'Mocca', '#7b5a46', 89900, true, 'https://byvalstore.com/product/cardigan-sweet-mocca/', 'img/p15-00.jpg', 780),
('Cardigan Sweet Candy', 'cardigans', 'Cardigan Sweet', null, 'Candy', '#f7a8c8', 89900, true, 'https://byvalstore.com/product/cardigan-sweet-candy/', 'img/p15-01.jpg', 790),
('Cardigan Sweet Navy', 'cardigans', 'Cardigan Sweet', null, 'Navy', '#1f2a4d', 89900, true, 'https://byvalstore.com/product/cardigan-sweet-navy/', 'img/p15-02.jpg', 800),
('Cardigan Sweet Vino', 'cardigans', 'Cardigan Sweet', null, 'Vino', '#6d1a2a', 89900, true, 'https://byvalstore.com/product/cardigan-sweet-vino/', 'img/p15-10.jpg', 810),
('Cardigan Sweet Yellow', 'cardigans', 'Cardigan Sweet', null, 'Yellow', '#f2cf4a', 89900, false, 'https://byvalstore.com/product/cardigan-sweet-yellow/', 'img/p15-11.jpg', 820),
('Cardigan Sweet Rosé', 'cardigans', 'Cardigan Sweet', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/cardigan-sweet-rose/', 'img/p15-12.jpg', 830),
('Cardigan Sweet Cherry', 'cardigans', 'Cardigan Sweet', null, 'Cherry', '#b3123a', 89900, false, 'https://byvalstore.com/product/cardigan-sweet-cherry/', 'img/p16-00.jpg', 840),
('Cardigan Sweet Blue', 'cardigans', 'Cardigan Sweet', null, 'Blue', '#7da7d9', 89900, true, null, 'img/p16-01.jpg', 850),
('Cardigan Autumn Rosé', 'cardigans', 'Cardigan Autumn', null, 'Rosé', '#f2b6c6', 89900, false, 'https://byvalstore.com/product/cardigan-autumn-rose/', 'img/p16-02.jpg', 860),
('Cardigan Autumn Yellow', 'cardigans', 'Cardigan Autumn', null, 'Yellow', '#f2cf4a', 89900, false, 'https://byvalstore.com/product/cardigan-autumn-yellow/', 'img/p16-10.jpg', 870),
('Cardigan Autumn Blue', 'cardigans', 'Cardigan Autumn', null, 'Blue', '#7da7d9', 89900, false, 'https://byvalstore.com/product/cardigan-autumn-blue/', 'img/p16-11.jpg', 880),
('Cardigan Autumn Red', 'cardigans', 'Cardigan Autumn', null, 'Red', '#c4161c', 89900, false, 'https://byvalstore.com/product/cardigan-autumn-red/', 'img/p16-12.jpg', 890)
) as v(nombre, categoria, referencia, titulo, color, hex, precio, agotado, link, foto, orden)
where not exists (select 1 from public.productos);
