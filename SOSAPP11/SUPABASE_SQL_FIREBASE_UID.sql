-- SOS Shield schema for Firebase Authentication + Supabase Database
-- Run this in Supabase SQL Editor.
-- Important: user_id/id columns are TEXT because Firebase UID is not a UUID.
-- This is a reset script for demo/project use. It drops old tables first.

drop table if exists emergency_alerts cascade;
drop table if exists medical_info cascade;
drop table if exists emergency_contacts cascade;
drop table if exists helpline_numbers cascade;
drop table if exists profiles cascade;

create table if not exists profiles (
  id text primary key,
  full_name text,
  username text,
  email text,
  phone text,
  photo_url text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists emergency_contacts (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  name text not null,
  phone text not null,
  relation text,
  is_primary boolean default false,
  created_at timestamptz default now()
);

create table if not exists medical_info (
  id uuid primary key default gen_random_uuid(),
  user_id text unique not null,
  blood_type text,
  dob text,
  weight text,
  height text,
  conditions text[] default '{}',
  allergies text[] default '{}',
  medications text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists emergency_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  user_email text,
  emergency_type text,
  message text not null,
  latitude double precision not null,
  longitude double precision not null,
  map_url text not null,
  status text default 'shared',
  created_at timestamptz default now()
);

create table if not exists helpline_numbers (
  id uuid primary key default gen_random_uuid(),
  user_id text,
  title text not null,
  phone text not null,
  category text,
  description text,
  is_default boolean default false,
  created_at timestamptz default now()
);

insert into helpline_numbers (title, phone, category, description, is_default)
values
('Police', '100', 'Police', 'Emergency police assistance', true),
('Ambulance', '108', 'Medical', 'Emergency ambulance service', true),
('Fire Brigade', '101', 'Fire', 'Fire and rescue service', true),
('National Emergency', '112', 'Emergency', 'Single emergency helpline', true),
('Women Helpline', '1091', 'Women Safety', 'Women safety helpline', true),
('Child Helpline', '1098', 'Child Safety', 'Child protection helpline', true)
on conflict do nothing;

-- For a college/demo project using Firebase Auth, keep RLS disabled at first.
-- After demo, create custom JWT or Edge Functions for production-level security.
alter table profiles disable row level security;
alter table emergency_contacts disable row level security;
alter table medical_info disable row level security;
alter table emergency_alerts disable row level security;
alter table helpline_numbers disable row level security;

-- Optional profile image bucket. If this gives a permission error, create bucket manually:
-- Storage > New bucket > profile_images > Public.
insert into storage.buckets (id, name, public)
values ('profile_images', 'profile_images', true)
on conflict (id) do nothing;
