-- =====================================================================
-- Struttura del database (schema public) - gestionale_calcio
-- RICOSTRUITA dagli export delle query sul catalogo di Supabase:
-- colonne, vincoli, regole di sicurezza (RLS), trigger e funzioni.
-- NON e' un dump ufficiale: mancano indici, permessi (GRANT) ed estensioni.
-- Le funzioni riportano il codice errore PT409 per i conflitti di modifica.
-- Servono: extension btree_gist (vincolo EXCLUDE) e lo schema app_private.
-- =====================================================================

create extension if not exists btree_gist;
create schema if not exists app_private;

-- Tabella di supporto (dedotta dalle funzioni): identita' anagrafica dell'atleta
create table if not exists app_private.athlete_identities (
  id uuid primary key default gen_random_uuid()
);

create table public.audit_logs (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  actor_profile_id uuid,
  action text not null,
  entity_type text not null,
  entity_id uuid not null,
  old_data jsonb,
  new_data jsonb,
  created_at timestamp with time zone not null default now(),
  constraint audit_logs_pkey PRIMARY KEY (id)
);

create table public.categories (
  id uuid not null default gen_random_uuid(),
  code text not null,
  name text not null,
  sort_order integer not null default 0,
  created_at timestamp with time zone not null default now(),
  constraint categories_code_key UNIQUE (code),
  constraint categories_pkey PRIMARY KEY (id)
);

create table public.competitions (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  season_id uuid not null,
  name text not null,
  created_at timestamp with time zone not null default now(),
  constraint competitions_pkey PRIMARY KEY (id)
);

create table public.evaluation_criteria (
  id uuid not null default gen_random_uuid(),
  template_id uuid not null,
  label text not null,
  code text not null,
  min_value numeric not null,
  max_value numeric not null,
  weight numeric not null,
  sort_order integer not null default 0,
  constraint evaluation_criteria_check CHECK (((max_value >= min_value) AND (weight >= (0)::numeric))),
  constraint evaluation_criteria_pkey PRIMARY KEY (id)
);

create table public.evaluation_templates (
  id uuid not null default gen_random_uuid(),
  team_id uuid,
  name text not null,
  description text,
  target_type text not null,
  is_active boolean not null default true,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint evaluation_templates_pkey PRIMARY KEY (id)
);

create table public.exercise_library (
  id uuid not null default gen_random_uuid(),
  team_id uuid,
  title text not null,
  description text,
  purpose text,
  category text,
  duration_minutes integer,
  material text,
  space_required text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  num_players integer,
  archived_at timestamp with time zone,
  create_request_id uuid,
  create_payload jsonb,
  template_version bigint not null default 1,
  constraint exercise_library_duration_minutes_check CHECK ((duration_minutes >= 0)),
  constraint exercise_library_pkey PRIMARY KEY (id)
);

create table public.formation_positions (
  id uuid not null default gen_random_uuid(),
  formation_id uuid not null,
  code text not null,
  label text not null,
  x_percent numeric not null,
  y_percent numeric not null,
  sort_order integer not null default 0,
  role_id uuid,
  is_goalkeeper boolean not null default false,
  constraint formation_positions_check CHECK ((((x_percent >= (0)::numeric) AND (x_percent <= (100)::numeric)) AND ((y_percent >= (0)::numeric) AND (y_percent <= (100)::numeric)))),
  constraint formation_positions_formation_id_code_key UNIQUE (formation_id, code),
  constraint formation_positions_pkey PRIMARY KEY (id)
);

create table public.formations (
  id uuid not null default gen_random_uuid(),
  team_id uuid,
  name text not null,
  description text,
  is_system boolean not null default false,
  created_at timestamp with time zone not null default now(),
  create_request_id uuid,
  create_payload jsonb,
  constraint formations_pkey PRIMARY KEY (id)
);

create table public.injuries (
  id uuid not null default gen_random_uuid(),
  player_id uuid not null,
  injury_date date,
  visit_date date,
  visit_type text,
  prognosis text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint injuries_pkey PRIMARY KEY (id)
);

create table public.match_assessment_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  finalization_id uuid not null,
  request_id uuid not null,
  payload jsonb not null,
  request_payload jsonb not null,
  saved_by uuid not null,
  saved_at timestamp with time zone not null default now(),
  constraint match_assessment_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_assessment_versions_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_assessment_versions_pkey PRIMARY KEY (id),
  constraint match_assessment_versions_request_id_key UNIQUE (request_id)
);

create table public.match_callup_changes (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  changed_by uuid not null,
  changed_at timestamp with time zone not null default now(),
  snapshot jsonb not null,
  constraint match_callup_changes_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_callup_changes_pkey PRIMARY KEY (id)
);

create table public.match_convocations (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  player_id uuid not null,
  shirt_number integer,
  status text not null,
  notes text,
  is_active boolean not null default true,
  season_player_id uuid,
  registration_id uuid,
  display_name_snapshot text,
  constraint match_convocations_match_id_player_id_key UNIQUE (match_id, player_id),
  constraint match_convocations_pkey PRIMARY KEY (id)
);

create table public.match_events (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  player_id uuid,
  related_player_id uuid,
  event_type text not null,
  minute integer,
  extra_minute integer,
  team_side text not null,
  description text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  goal_kind text,
  period integer,
  period_minute integer,
  event_second integer,
  period_elapsed_seconds integer,
  sequence_no bigint,
  scorer_name text,
  assist_name_snapshot text,
  archived_at timestamp with time zone,
  create_request_id uuid,
  create_payload jsonb,
  shot_zone text,
  assist_zone text,
  goal_note text,
  goal_has_assist boolean not null default false,
  zone_scheme text not null default '6x5_author_attacking_up_v1'::text,
  card_kind text,
  card_reason text,
  card_source text,
  card_minute text,
  card_second integer,
  card_period integer,
  card_period_minute integer,
  card_extra_minute integer,
  card_period_elapsed_seconds integer,
  card_sequence_no bigint,
  card_request_id uuid,
  card_payload jsonb,
  card_archived_at timestamp with time zone,
  card_issued_at timestamp with time zone,
  constraint match_events_assist_zone_format CHECK (((assist_zone IS NULL) OR (assist_zone ~ '^[A-F][1-5]$'::text))),
  constraint match_events_card_kind CHECK ((card_kind = ANY (ARRAY['yellow'::text, 'red'::text, 'second_yellow'::text]))),
  constraint match_events_card_minute_format CHECK (((card_minute IS NULL) OR (card_minute ~ '^[0-9]{1,3}([+][0-9]{1,2})?$'::text))),
  constraint match_events_card_reason_length CHECK (((card_reason IS NULL) OR (length(card_reason) <= 500))),
  constraint match_events_card_source CHECK ((card_source = ANY (ARRAY['referee'::text, 'assistant_referee'::text, 'fourth_official'::text, 'other'::text]))),
  constraint match_events_extra_minute_check CHECK ((extra_minute >= 0)),
  constraint match_events_goal_note_length CHECK (((goal_note IS NULL) OR (length(goal_note) <= 500))),
  constraint match_events_minute_check CHECK ((minute >= 0)),
  constraint match_events_pkey PRIMARY KEY (id),
  constraint match_events_shot_zone_format CHECK (((shot_zone IS NULL) OR (shot_zone ~ '^[A-F][1-5]$'::text)))
);

create table public.match_game_changes (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  action text not null,
  changed_by uuid not null,
  changed_at timestamp with time zone not null default now(),
  snapshot jsonb not null,
  constraint match_game_changes_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_game_changes_pkey PRIMARY KEY (id)
);

create table public.match_game_finalizations (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  request_id uuid not null,
  source_game_revision bigint not null,
  finalized_game_revision bigint not null,
  result_version_id uuid not null,
  lineup_version_id uuid not null,
  substitution_version_id uuid,
  timeline_order_version_id uuid,
  policy_version text not null,
  preview_snapshot jsonb not null,
  stats_snapshot jsonb not null default '[]'::jsonb,
  review_payload jsonb not null,
  finalized_by uuid not null,
  finalized_at timestamp with time zone not null default now(),
  constraint match_game_finalizations_id_match_id_key UNIQUE (id, match_id),
  constraint match_game_finalizations_match_id_finalized_game_revision_key UNIQUE (match_id, finalized_game_revision),
  constraint match_game_finalizations_pkey PRIMARY KEY (id),
  constraint match_game_finalizations_request_id_key UNIQUE (request_id)
);

create table public.match_game_reopenings (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  finalization_id uuid not null,
  request_id uuid not null,
  reason text not null,
  reopened_by uuid not null,
  reopened_at timestamp with time zone not null default now(),
  constraint match_game_reopenings_finalization_id_key UNIQUE (finalization_id),
  constraint match_game_reopenings_pkey PRIMARY KEY (id),
  constraint match_game_reopenings_reason_check CHECK (((length(TRIM(BOTH FROM reason)) >= 10) AND (length(TRIM(BOTH FROM reason)) <= 500))),
  constraint match_game_reopenings_request_id_key UNIQUE (request_id)
);

create table public.match_lineup_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  source_callups_revision bigint not null,
  action text not null,
  formation_id uuid,
  formation_snapshot jsonb,
  assignments_snapshot jsonb not null default '[]'::jsonb,
  bench_snapshot jsonb not null default '[]'::jsonb,
  saved_by uuid not null,
  saved_at timestamp with time zone not null default now(),
  constraint match_lineup_versions_action_check CHECK ((action = ANY (ARRAY['save'::text, 'reset'::text]))),
  constraint match_lineup_versions_check CHECK ((((action = 'save'::text) AND (formation_id IS NOT NULL) AND (formation_snapshot IS NOT NULL)) OR ((action = 'reset'::text) AND (formation_id IS NULL) AND (formation_snapshot IS NULL)))),
  constraint match_lineup_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_lineup_versions_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_lineup_versions_pkey PRIMARY KEY (id)
);

create table public.match_lineups (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  player_id uuid not null,
  formation_position_id uuid,
  position_code text,
  is_starter boolean not null default false,
  minutes_played integer,
  notes text,
  is_active boolean not null default true,
  constraint match_lineups_match_id_player_id_key UNIQUE (match_id, player_id),
  constraint match_lineups_minutes_played_check CHECK ((minutes_played >= 0)),
  constraint match_lineups_pkey PRIMARY KEY (id)
);

create table public.match_result_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  game_revision bigint not null,
  own_goals integer not null,
  opponent_goals integer not null,
  goal_log_complete boolean not null,
  snapshot jsonb not null,
  confirmed_by uuid not null,
  confirmed_at timestamp with time zone not null default now(),
  constraint match_result_versions_goal_log_complete_check CHECK (goal_log_complete),
  constraint match_result_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_result_versions_match_id_game_revision_key UNIQUE (match_id, game_revision),
  constraint match_result_versions_opponent_goals_check CHECK (((opponent_goals >= 0) AND (opponent_goals <= 99))),
  constraint match_result_versions_own_goals_check CHECK (((own_goals >= 0) AND (own_goals <= 99))),
  constraint match_result_versions_pkey PRIMARY KEY (id)
);

create table public.match_substitution_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  action text not null,
  substitutions jsonb not null default '[]'::jsonb,
  snapshot jsonb not null,
  saved_by uuid not null,
  saved_at timestamp with time zone not null default now(),
  constraint match_substitution_versions_action_check CHECK ((action = ANY (ARRAY['save'::text, 'reset'::text]))),
  constraint match_substitution_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_substitution_versions_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_substitution_versions_pkey PRIMARY KEY (id)
);

create table public.match_substitutions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  player_in_id uuid not null,
  player_out_id uuid not null,
  minute integer not null,
  reason text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint match_substitutions_check CHECK ((player_in_id <> player_out_id)),
  constraint match_substitutions_minute_check CHECK ((minute >= 0)),
  constraint match_substitutions_pkey PRIMARY KEY (id)
);

create table public.match_tactical_plan_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  revision bigint not null,
  lineup_version_id uuid,
  action text not null,
  plan jsonb not null,
  snapshot jsonb not null,
  saved_by uuid not null,
  saved_at timestamp with time zone not null default now(),
  constraint match_tactical_plan_versions_action_check CHECK ((action = ANY (ARRAY['save'::text, 'reset'::text]))),
  constraint match_tactical_plan_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_tactical_plan_versions_match_id_revision_key UNIQUE (match_id, revision),
  constraint match_tactical_plan_versions_pkey PRIMARY KEY (id)
);

create table public.match_team_evaluations (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  team_side text not null,
  athletic_level integer,
  technical_level integer,
  tactical_level integer,
  personality integer,
  collective_performance text,
  strengths text,
  weaknesses text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint match_team_evaluations_pkey PRIMARY KEY (id)
);

create table public.match_timeline_order_versions (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  game_revision bigint not null,
  orders jsonb not null,
  saved_by uuid not null,
  saved_at timestamp with time zone not null default now(),
  constraint match_timeline_order_versions_id_match_id_key UNIQUE (id, match_id),
  constraint match_timeline_order_versions_match_id_game_revision_key UNIQUE (match_id, game_revision),
  constraint match_timeline_order_versions_pkey PRIMARY KEY (id)
);

create table public.matches (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  season_id uuid not null,
  competition_id uuid,
  match_date date not null,
  kickoff_time time without time zone,
  opponent_name text not null,
  is_home boolean not null default false,
  location text,
  half_duration_minutes integer not null,
  formation_id uuid,
  convocation_date date,
  convocation_time time without time zone,
  convocation_location text,
  status text not null,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  create_request_id uuid,
  create_payload jsonb,
  extra_time_1 integer not null default 0,
  extra_time_2 integer not null default 0,
  callups_revision bigint not null default 0,
  lineup_revision bigint not null default 0,
  active_lineup_version_id uuid,
  game_initialized_at timestamp with time zone,
  game_finalized_at timestamp with time zone,
  game_revision bigint not null default 0,
  game_roster_snapshot jsonb,
  game_lineup_version_id uuid,
  pre_game_status text,
  tactical_plan_revision bigint not null default 0,
  active_tactical_plan_version_id uuid,
  game_tactical_plan_snapshot jsonb,
  substitutions_revision bigint not null default 0,
  active_substitution_version_id uuid,
  game_substitutions_snapshot jsonb,
  active_timeline_order_version_id uuid,
  active_result_version_id uuid,
  active_game_finalization_id uuid,
  assessment_revision bigint not null default 0,
  active_assessment_version_id uuid,
  constraint matches_extra_time_1_range CHECK (((extra_time_1 >= 0) AND (extra_time_1 <= 30))),
  constraint matches_extra_time_2_range CHECK (((extra_time_2 >= 0) AND (extra_time_2 <= 30))),
  constraint matches_pkey PRIMARY KEY (id)
);

create table public.measurements (
  id uuid not null default gen_random_uuid(),
  player_id uuid not null,
  measurement_date date not null,
  height_cm numeric,
  weight_kg numeric,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint measurements_height_cm_check CHECK ((height_cm > (0)::numeric)),
  constraint measurements_pkey PRIMARY KEY (id),
  constraint measurements_weight_kg_check CHECK ((weight_kg > (0)::numeric))
);

create table public.media_files (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  owner_type text not null,
  owner_id uuid not null,
  media_type text not null,
  category text,
  title text,
  description text,
  file_name text not null,
  storage_path text not null,
  mime_type text,
  file_size_bytes bigint,
  width integer,
  height integer,
  duration_seconds integer,
  thumbnail_path text,
  visibility text not null default 'private'::text,
  is_current boolean not null default false,
  uploaded_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  bucket_id text,
  photo_upload_state text,
  photo_context_id uuid,
  constraint media_files_check CHECK (((NOT is_current) OR ((owner_type = 'player'::text) AND (media_type = 'image'::text) AND (category = 'profile'::text)))),
  constraint media_files_duration_seconds_check CHECK ((duration_seconds >= 0)),
  constraint media_files_file_size_bytes_check CHECK ((file_size_bytes >= 0)),
  constraint media_files_height_check CHECK ((height > 0)),
  constraint media_files_photo_upload_state_check CHECK ((photo_upload_state = ANY (ARRAY['pending'::text, 'ready'::text]))),
  constraint media_files_pkey PRIMARY KEY (id),
  constraint media_files_storage_path_key UNIQUE (storage_path),
  constraint media_files_width_check CHECK ((width > 0))
);

create table public.notifications (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  recipient_profile_id uuid not null,
  title text not null,
  body text,
  type text not null,
  reference_type text,
  reference_id uuid,
  is_read boolean not null default false,
  read_at timestamp with time zone,
  created_at timestamp with time zone not null default now(),
  constraint notifications_pkey PRIMARY KEY (id)
);

create table public.people (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  first_name text not null,
  last_name text not null,
  birth_date date,
  gender text,
  nationality text,
  phone text,
  email text,
  federation_id text,
  photo_url text,
  notes text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint people_pkey PRIMARY KEY (id)
);

create table public.phv_measurements (
  id uuid not null default gen_random_uuid(),
  player_id uuid not null,
  measurement_date date not null,
  height_cm numeric not null,
  weight_kg numeric not null,
  sitting_height_cm numeric not null,
  leg_length_cm numeric not null,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint phv_measurements_height_cm_check CHECK ((height_cm > (0)::numeric)),
  constraint phv_measurements_leg_length_cm_check CHECK ((leg_length_cm > (0)::numeric)),
  constraint phv_measurements_pkey PRIMARY KEY (id),
  constraint phv_measurements_sitting_height_cm_check CHECK ((sitting_height_cm > (0)::numeric)),
  constraint phv_measurements_weight_kg_check CHECK ((weight_kg > (0)::numeric))
);

create table public.player_evaluation_scores (
  id uuid not null default gen_random_uuid(),
  evaluation_id uuid not null,
  criterion_id uuid not null,
  score numeric not null,
  notes text,
  constraint player_evaluation_scores_evaluation_id_criterion_id_key UNIQUE (evaluation_id, criterion_id),
  constraint player_evaluation_scores_pkey PRIMARY KEY (id)
);

create table public.player_evaluations (
  id uuid not null default gen_random_uuid(),
  player_id uuid not null,
  season_id uuid not null,
  evaluation_date date not null,
  template_id uuid,
  match_id uuid,
  training_id uuid,
  overall_rating numeric,
  strengths text,
  weaknesses text,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint player_evaluations_pkey PRIMARY KEY (id)
);

create table public.player_history_shares (
  id uuid not null default extensions.gen_random_uuid(),
  transfer_id uuid not null,
  status text not null default 'draft'::text,
  scope jsonb not null default '{}'::jsonb,
  created_at timestamp with time zone not null default now(),
  constraint player_history_shares_pkey PRIMARY KEY (id),
  constraint player_history_shares_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'revoked'::text])))
);

create table public.player_match_stats (
  id uuid not null default gen_random_uuid(),
  match_id uuid not null,
  player_id uuid not null,
  minutes_played integer not null,
  is_starter boolean not null default false,
  goals integer not null,
  assists integer not null,
  yellow_cards integer not null,
  red_cards integer not null,
  rating numeric,
  notes text,
  created_at timestamp with time zone not null default now(),
  finalization_id uuid,
  participated boolean,
  own_goals integer not null default 0,
  constraint player_match_stats_assists_check CHECK ((assists >= 0)),
  constraint player_match_stats_goals_check CHECK ((goals >= 0)),
  constraint player_match_stats_match_id_player_id_key UNIQUE (match_id, player_id),
  constraint player_match_stats_minutes_played_check CHECK ((minutes_played >= 0)),
  constraint player_match_stats_pkey PRIMARY KEY (id),
  constraint player_match_stats_red_cards_check CHECK ((red_cards >= 0)),
  constraint player_match_stats_yellow_cards_check CHECK ((yellow_cards >= 0)),
  constraint player_stats_own_goals_check CHECK ((own_goals >= 0))
);

create table public.player_registrations (
  id uuid not null default extensions.gen_random_uuid(),
  athlete_identity_id uuid not null,
  player_id uuid not null,
  team_id uuid not null,
  valid_from date not null,
  valid_to date,
  status text not null default 'confirmed'::text,
  origin text not null default 'manual'::text,
  created_at timestamp with time zone not null default now(),
  constraint player_registrations_athlete_identity_id_daterange_excl EXCLUDE USING gist (athlete_identity_id WITH =, daterange(valid_from, valid_to, '[)'::text) WITH &&) WHERE ((status = 'confirmed'::text)),
  constraint player_registrations_check CHECK (((valid_to IS NULL) OR (valid_to > valid_from))),
  constraint player_registrations_id_player_id_key UNIQUE (id, player_id),
  constraint player_registrations_origin_check CHECK ((origin = ANY (ARRAY['manual'::text, 'legacy_inferred'::text, 'transfer'::text]))),
  constraint player_registrations_pkey PRIMARY KEY (id),
  constraint player_registrations_status_check CHECK ((status = ANY (ARRAY['confirmed'::text, 'void'::text])))
);

create table public.player_transfers (
  id uuid not null default extensions.gen_random_uuid(),
  athlete_identity_id uuid not null,
  source_registration_id uuid not null,
  destination_team_id uuid not null,
  destination_registration_id uuid not null,
  effective_on date not null,
  status text not null default 'completed'::text,
  administrative_actor text not null,
  reason text not null,
  completed_at timestamp with time zone not null default now(),
  constraint player_transfers_destination_registration_id_key UNIQUE (destination_registration_id),
  constraint player_transfers_pkey PRIMARY KEY (id),
  constraint player_transfers_source_registration_id_key UNIQUE (source_registration_id),
  constraint player_transfers_status_check CHECK ((status = 'completed'::text))
);

create table public.players (
  id uuid not null default gen_random_uuid(),
  person_id uuid not null,
  team_id uuid not null,
  shirt_number integer,
  preferred_foot text,
  height_cm numeric,
  weight_kg numeric,
  position_group text,
  primary_role_id uuid,
  secondary_role_id uuid,
  custom_role text,
  is_active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  athlete_identity_id uuid not null,
  constraint players_height_cm_check CHECK ((height_cm > (0)::numeric)),
  constraint players_id_team_id_athlete_identity_id_key UNIQUE (id, team_id, athlete_identity_id),
  constraint players_person_id_key UNIQUE (person_id),
  constraint players_pkey PRIMARY KEY (id),
  constraint players_weight_kg_check CHECK ((weight_kg > (0)::numeric))
);

create table public.profiles (
  id uuid not null,
  team_id uuid,
  full_name text not null,
  email text not null,
  phone text,
  role text not null default 'player'::text,
  player_id uuid,
  avatar_url text,
  is_active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint profiles_pkey PRIMARY KEY (id),
  constraint profiles_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'coach'::text, 'assistant_coach'::text, 'player'::text])))
);

create table public.role_definitions (
  id uuid not null default gen_random_uuid(),
  team_id uuid,
  name text not null,
  code text not null,
  position_group text not null,
  description text,
  is_system boolean not null default false,
  created_at timestamp with time zone not null default now(),
  constraint role_definitions_pkey PRIMARY KEY (id)
);

create table public.role_instructions (
  id uuid not null default gen_random_uuid(),
  role_id uuid not null,
  phase text not null,
  instruction text not null,
  sort_order integer not null default 0,
  constraint role_instructions_pkey PRIMARY KEY (id)
);

create table public.scouting_reports (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  season_id uuid not null,
  person_id uuid,
  first_name text not null,
  last_name text not null,
  birth_date date,
  team_name text,
  position text,
  report_date date not null,
  reason text,
  description text,
  overall_rating numeric,
  potential_rating numeric,
  status text not null,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint scouting_reports_pkey PRIMARY KEY (id)
);

create table public.season_players (
  id uuid not null default gen_random_uuid(),
  season_id uuid not null,
  player_id uuid not null,
  shirt_number integer,
  role_id uuid,
  secondary_role_id uuid,
  custom_role text,
  status text not null,
  joined_on date,
  left_on date,
  notes text,
  registration_id uuid not null,
  updated_at timestamp with time zone not null default now(),
  constraint season_players_check CHECK (((left_on IS NULL) OR (joined_on IS NULL) OR (left_on >= joined_on))),
  constraint season_players_pkey PRIMARY KEY (id),
  constraint season_players_season_id_player_id_key UNIQUE (season_id, player_id)
);

create table public.seasons (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  name text not null,
  start_date date,
  end_date date,
  is_active boolean not null default false,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  squad_id uuid not null,
  category_id uuid not null,
  constraint seasons_check CHECK (((end_date IS NULL) OR (start_date IS NULL) OR (end_date >= start_date))),
  constraint seasons_id_team_unique UNIQUE (id, team_id),
  constraint seasons_pkey PRIMARY KEY (id),
  constraint seasons_squad_name_unique UNIQUE (squad_id, name)
);

create table public.squads (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  name text not null,
  category_id uuid not null,
  is_active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint squads_id_team_id_key UNIQUE (id, team_id),
  constraint squads_pkey PRIMARY KEY (id),
  constraint squads_team_id_name_key UNIQUE (team_id, name)
);

create table public.staff_assignments (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  membership_id uuid not null,
  season_id uuid not null,
  staff_role text not null,
  starts_on date not null,
  ends_on date,
  is_active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint staff_assignments_check CHECK (((ends_on IS NULL) OR (ends_on >= starts_on))),
  constraint staff_assignments_pkey PRIMARY KEY (id),
  constraint staff_assignments_staff_role_check CHECK ((staff_role = ANY (ARRAY['head_coach'::text, 'assistant_coach'::text, 'fitness_coach'::text, 'goalkeeper_coach'::text])))
);

create table public.team_memberships (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  profile_id uuid not null,
  organization_role text not null default 'staff'::text,
  is_active boolean not null default true,
  joined_at timestamp with time zone not null default now(),
  left_at timestamp with time zone,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint team_memberships_check CHECK (((left_at IS NULL) OR (left_at >= joined_at))),
  constraint team_memberships_id_team_id_key UNIQUE (id, team_id),
  constraint team_memberships_organization_role_check CHECK ((organization_role = ANY (ARRAY['club_admin'::text, 'technical_director'::text, 'staff'::text, 'player'::text]))),
  constraint team_memberships_pkey PRIMARY KEY (id),
  constraint team_memberships_team_id_profile_id_key UNIQUE (team_id, profile_id)
);

create table public.teams (
  id uuid not null default gen_random_uuid(),
  name text not null,
  short_name text,
  logo_url text,
  description text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint teams_pkey PRIMARY KEY (id)
);

create table public.training_attendance (
  id uuid not null default gen_random_uuid(),
  training_id uuid not null,
  player_id uuid not null,
  status text not null,
  reason text,
  arrival_time time without time zone,
  notes text,
  recorded_by uuid,
  created_at timestamp with time zone not null default now(),
  participant_id uuid,
  constraint training_attendance_pkey PRIMARY KEY (id),
  constraint training_attendance_training_id_player_id_key UNIQUE (training_id, player_id)
);

create table public.training_attendance_closure_rows (
  closure_id uuid not null,
  participant_id uuid not null,
  season_player_id uuid not null,
  player_id uuid not null,
  status text not null,
  constraint training_attendance_closure_rows_pkey PRIMARY KEY (closure_id, participant_id),
  constraint training_attendance_closure_rows_status_check CHECK ((status = ANY (ARRAY['present'::text, 'late'::text, 'absent'::text, 'excused'::text, 'injured'::text])))
);

create table public.training_attendance_closures (
  id uuid not null default gen_random_uuid(),
  training_id uuid not null,
  source_revision bigint not null,
  closed_at timestamp with time zone not null default now(),
  closed_by uuid not null,
  participant_count integer not null,
  reopened_at timestamp with time zone,
  reopened_by uuid,
  reopen_reason text,
  constraint training_attendance_closures_check CHECK ((((reopened_at IS NULL) AND (reopened_by IS NULL) AND (reopen_reason IS NULL)) OR ((reopened_at IS NOT NULL) AND (reopened_by IS NOT NULL) AND (length(TRIM(BOTH FROM reopen_reason)) >= 10)))),
  constraint training_attendance_closures_id_training_id_key UNIQUE (id, training_id),
  constraint training_attendance_closures_participant_count_check CHECK ((participant_count > 0)),
  constraint training_attendance_closures_pkey PRIMARY KEY (id)
);

create table public.training_exercises (
  id uuid not null default gen_random_uuid(),
  training_id uuid not null,
  exercise_library_id uuid,
  title text not null,
  description text,
  purpose text,
  num_players integer,
  duration_minutes integer,
  material text,
  space_required text,
  sort_order integer not null default 0,
  created_at timestamp with time zone not null default now(),
  archived_at timestamp with time zone,
  create_request_id uuid,
  create_payload jsonb,
  source_library_version bigint,
  constraint training_exercises_duration_minutes_check CHECK ((duration_minutes >= 0)),
  constraint training_exercises_pkey PRIMARY KEY (id)
);

create table public.training_participants (
  id uuid not null default gen_random_uuid(),
  training_id uuid not null,
  season_player_id uuid not null,
  player_id uuid not null,
  registration_id uuid not null,
  display_name_snapshot text not null,
  created_at timestamp with time zone not null default now(),
  constraint training_participants_id_training_id_player_id_key UNIQUE (id, training_id, player_id),
  constraint training_participants_pkey PRIMARY KEY (id),
  constraint training_participants_training_id_player_id_key UNIQUE (training_id, player_id)
);

create table public.trainings (
  id uuid not null default gen_random_uuid(),
  team_id uuid not null,
  season_id uuid not null,
  training_date date not null,
  start_time time without time zone,
  end_time time without time zone,
  location text,
  title text,
  objective text,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  attendance_finalized_at timestamp with time zone,
  session_status text not null default 'scheduled'::text,
  create_request_id uuid,
  create_payload jsonb,
  exercises_revision bigint not null default 0,
  attendance_initialized_at timestamp with time zone,
  attendance_revision bigint not null default 0,
  active_attendance_closure_id uuid,
  constraint trainings_pkey PRIMARY KEY (id),
  constraint trainings_session_status_check CHECK ((session_status = ANY (ARRAY['scheduled'::text, 'completed'::text, 'cancelled'::text])))
);

create table public.vam_tests (
  id uuid not null default gen_random_uuid(),
  player_id uuid not null,
  test_date date not null,
  steps_completed integer not null,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  constraint vam_tests_pkey PRIMARY KEY (id),
  constraint vam_tests_steps_completed_check CHECK ((steps_completed >= 0))
);

-- Chiavi esterne

alter table public.seasons add constraint seasons_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT;
alter table public.seasons add constraint seasons_squad_team_fk FOREIGN KEY (squad_id, team_id) REFERENCES squads(id, team_id) ON DELETE RESTRICT;
alter table public.seasons add constraint seasons_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.profiles add constraint profiles_auth_fk FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.profiles add constraint profiles_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.profiles add constraint profiles_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.people add constraint people_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.players add constraint players_athlete_identity_id_fkey FOREIGN KEY (athlete_identity_id) REFERENCES app_private.athlete_identities(id) ON DELETE RESTRICT;
alter table public.players add constraint players_person_id_fk FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE RESTRICT;
alter table public.players add constraint players_primary_role_id_fk FOREIGN KEY (primary_role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.players add constraint players_secondary_role_id_fk FOREIGN KEY (secondary_role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.players add constraint players_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.season_players add constraint season_players_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.season_players add constraint season_players_registration_id_player_id_fkey FOREIGN KEY (registration_id, player_id) REFERENCES player_registrations(id, player_id) ON DELETE RESTRICT;
alter table public.season_players add constraint season_players_role_id_fk FOREIGN KEY (role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.season_players add constraint season_players_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.season_players add constraint season_players_secondary_role_id_fk FOREIGN KEY (secondary_role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.role_definitions add constraint role_definitions_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.role_instructions add constraint role_instructions_role_id_fk FOREIGN KEY (role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.formations add constraint formations_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.formation_positions add constraint formation_positions_formation_id_fk FOREIGN KEY (formation_id) REFERENCES formations(id) ON DELETE RESTRICT;
alter table public.formation_positions add constraint formation_positions_role_id_fk FOREIGN KEY (role_id) REFERENCES role_definitions(id) ON DELETE RESTRICT;
alter table public.trainings add constraint trainings_active_closure_fk FOREIGN KEY (active_attendance_closure_id, id) REFERENCES training_attendance_closures(id, training_id) ON DELETE RESTRICT;
alter table public.trainings add constraint trainings_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.trainings add constraint trainings_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.trainings add constraint trainings_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.training_exercises add constraint training_exercises_exercise_library_id_fk FOREIGN KEY (exercise_library_id) REFERENCES exercise_library(id) ON DELETE RESTRICT;
alter table public.training_exercises add constraint training_exercises_training_id_fk FOREIGN KEY (training_id) REFERENCES trainings(id) ON DELETE RESTRICT;
alter table public.exercise_library add constraint exercise_library_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.exercise_library add constraint exercise_library_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.training_attendance add constraint attendance_participant_link FOREIGN KEY (participant_id, training_id, player_id) REFERENCES training_participants(id, training_id, player_id) ON DELETE RESTRICT;
alter table public.training_attendance add constraint training_attendance_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.training_attendance add constraint training_attendance_recorded_by_fk FOREIGN KEY (recorded_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.training_attendance add constraint training_attendance_training_id_fk FOREIGN KEY (training_id) REFERENCES trainings(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_assessment_fk FOREIGN KEY (active_assessment_version_id, id) REFERENCES match_assessment_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_game_finalization_fk FOREIGN KEY (active_game_finalization_id, id) REFERENCES match_game_finalizations(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_lineup_version_fk FOREIGN KEY (active_lineup_version_id, id) REFERENCES match_lineup_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_result_version_fk FOREIGN KEY (active_result_version_id, id) REFERENCES match_result_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_substitutions_fk FOREIGN KEY (active_substitution_version_id, id) REFERENCES match_substitution_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_tactical_plan_fk FOREIGN KEY (active_tactical_plan_version_id, id) REFERENCES match_tactical_plan_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_active_timeline_order_fk FOREIGN KEY (active_timeline_order_version_id, id) REFERENCES match_timeline_order_versions(id, match_id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_competition_id_fk FOREIGN KEY (competition_id) REFERENCES competitions(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_formation_id_fk FOREIGN KEY (formation_id) REFERENCES formations(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_game_lineup_version_id_fkey FOREIGN KEY (game_lineup_version_id) REFERENCES match_lineup_versions(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.matches add constraint matches_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.match_convocations add constraint match_convocations_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_convocations add constraint match_convocations_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_convocations add constraint match_convocations_registration_id_fkey FOREIGN KEY (registration_id) REFERENCES player_registrations(id) ON DELETE RESTRICT;
alter table public.match_convocations add constraint match_convocations_season_player_id_fkey FOREIGN KEY (season_player_id) REFERENCES season_players(id) ON DELETE RESTRICT;
alter table public.match_lineups add constraint match_lineups_formation_position_id_fk FOREIGN KEY (formation_position_id) REFERENCES formation_positions(id) ON DELETE RESTRICT;
alter table public.match_lineups add constraint match_lineups_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_lineups add constraint match_lineups_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_events add constraint match_events_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_events add constraint match_events_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_events add constraint match_events_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_events add constraint match_events_related_player_id_fk FOREIGN KEY (related_player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_substitutions add constraint match_substitutions_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_substitutions add constraint match_substitutions_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_substitutions add constraint match_substitutions_player_in_id_fk FOREIGN KEY (player_in_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_substitutions add constraint match_substitutions_player_out_id_fk FOREIGN KEY (player_out_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.evaluation_templates add constraint evaluation_templates_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.evaluation_templates add constraint evaluation_templates_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.evaluation_criteria add constraint evaluation_criteria_template_id_fk FOREIGN KEY (template_id) REFERENCES evaluation_templates(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_template_id_fk FOREIGN KEY (template_id) REFERENCES evaluation_templates(id) ON DELETE RESTRICT;
alter table public.player_evaluations add constraint player_evaluations_training_id_fk FOREIGN KEY (training_id) REFERENCES trainings(id) ON DELETE RESTRICT;
alter table public.player_evaluation_scores add constraint player_evaluation_scores_criterion_id_fk FOREIGN KEY (criterion_id) REFERENCES evaluation_criteria(id) ON DELETE RESTRICT;
alter table public.player_evaluation_scores add constraint player_evaluation_scores_evaluation_id_fk FOREIGN KEY (evaluation_id) REFERENCES player_evaluations(id) ON DELETE RESTRICT;
alter table public.scouting_reports add constraint scouting_reports_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.scouting_reports add constraint scouting_reports_person_id_fk FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE RESTRICT;
alter table public.scouting_reports add constraint scouting_reports_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.scouting_reports add constraint scouting_reports_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.player_match_stats add constraint player_match_stats_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.player_match_stats add constraint player_match_stats_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.player_match_stats add constraint player_stats_finalization_fk FOREIGN KEY (finalization_id, match_id) REFERENCES match_game_finalizations(id, match_id) ON DELETE RESTRICT;
alter table public.notifications add constraint notifications_recipient_profile_id_fk FOREIGN KEY (recipient_profile_id) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.notifications add constraint notifications_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.audit_logs add constraint audit_logs_actor_profile_id_fk FOREIGN KEY (actor_profile_id) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.audit_logs add constraint audit_logs_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.media_files add constraint media_files_photo_context_id_fkey FOREIGN KEY (photo_context_id) REFERENCES season_players(id) ON DELETE RESTRICT;
alter table public.media_files add constraint media_files_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.media_files add constraint media_files_uploaded_by_fk FOREIGN KEY (uploaded_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.competitions add constraint competitions_season_id_fk FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE RESTRICT;
alter table public.competitions add constraint competitions_team_id_fk FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.measurements add constraint measurements_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.measurements add constraint measurements_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.injuries add constraint injuries_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.injuries add constraint injuries_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.vam_tests add constraint vam_tests_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.vam_tests add constraint vam_tests_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.phv_measurements add constraint phv_measurements_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.phv_measurements add constraint phv_measurements_player_id_fk FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.match_team_evaluations add constraint match_team_evaluations_created_by_fk FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_team_evaluations add constraint match_team_evaluations_match_id_fk FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.squads add constraint squads_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT;
alter table public.squads add constraint squads_team_id_fkey FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.team_memberships add constraint team_memberships_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.team_memberships add constraint team_memberships_team_id_fkey FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE RESTRICT;
alter table public.staff_assignments add constraint staff_assignments_membership_id_team_id_fkey FOREIGN KEY (membership_id, team_id) REFERENCES team_memberships(id, team_id) ON DELETE RESTRICT;
alter table public.staff_assignments add constraint staff_assignments_season_id_team_id_fkey FOREIGN KEY (season_id, team_id) REFERENCES seasons(id, team_id) ON DELETE RESTRICT;
alter table public.player_registrations add constraint player_registrations_athlete_identity_id_fkey FOREIGN KEY (athlete_identity_id) REFERENCES app_private.athlete_identities(id) ON DELETE RESTRICT;
alter table public.player_registrations add constraint player_registrations_player_id_team_id_athlete_identity_id_fkey FOREIGN KEY (player_id, team_id, athlete_identity_id) REFERENCES players(id, team_id, athlete_identity_id) ON DELETE RESTRICT;
alter table public.player_transfers add constraint player_transfers_athlete_identity_id_fkey FOREIGN KEY (athlete_identity_id) REFERENCES app_private.athlete_identities(id);
alter table public.player_transfers add constraint player_transfers_destination_registration_id_fkey FOREIGN KEY (destination_registration_id) REFERENCES player_registrations(id);
alter table public.player_transfers add constraint player_transfers_destination_team_id_fkey FOREIGN KEY (destination_team_id) REFERENCES teams(id);
alter table public.player_transfers add constraint player_transfers_source_registration_id_fkey FOREIGN KEY (source_registration_id) REFERENCES player_registrations(id);
alter table public.player_history_shares add constraint player_history_shares_transfer_id_fkey FOREIGN KEY (transfer_id) REFERENCES player_transfers(id);
alter table public.training_participants add constraint training_participants_player_id_fkey FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.training_participants add constraint training_participants_registration_id_fkey FOREIGN KEY (registration_id) REFERENCES player_registrations(id) ON DELETE RESTRICT;
alter table public.training_participants add constraint training_participants_season_player_id_fkey FOREIGN KEY (season_player_id) REFERENCES season_players(id) ON DELETE RESTRICT;
alter table public.training_participants add constraint training_participants_training_id_fkey FOREIGN KEY (training_id) REFERENCES trainings(id) ON DELETE RESTRICT;
alter table public.training_attendance_closures add constraint training_attendance_closures_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.training_attendance_closures add constraint training_attendance_closures_reopened_by_fkey FOREIGN KEY (reopened_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.training_attendance_closures add constraint training_attendance_closures_training_id_fkey FOREIGN KEY (training_id) REFERENCES trainings(id) ON DELETE RESTRICT;
alter table public.training_attendance_closure_rows add constraint training_attendance_closure_rows_closure_id_fkey FOREIGN KEY (closure_id) REFERENCES training_attendance_closures(id) ON DELETE RESTRICT;
alter table public.training_attendance_closure_rows add constraint training_attendance_closure_rows_participant_id_fkey FOREIGN KEY (participant_id) REFERENCES training_participants(id) ON DELETE RESTRICT;
alter table public.training_attendance_closure_rows add constraint training_attendance_closure_rows_player_id_fkey FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE RESTRICT;
alter table public.training_attendance_closure_rows add constraint training_attendance_closure_rows_season_player_id_fkey FOREIGN KEY (season_player_id) REFERENCES season_players(id) ON DELETE RESTRICT;
alter table public.match_callup_changes add constraint match_callup_changes_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_callup_changes add constraint match_callup_changes_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_lineup_versions add constraint match_lineup_versions_formation_id_fkey FOREIGN KEY (formation_id) REFERENCES formations(id) ON DELETE RESTRICT;
alter table public.match_lineup_versions add constraint match_lineup_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_lineup_versions add constraint match_lineup_versions_saved_by_fkey FOREIGN KEY (saved_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_game_changes add constraint match_game_changes_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_game_changes add constraint match_game_changes_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_tactical_plan_versions add constraint match_tactical_plan_versions_lineup_version_id_fkey FOREIGN KEY (lineup_version_id) REFERENCES match_lineup_versions(id) ON DELETE RESTRICT;
alter table public.match_tactical_plan_versions add constraint match_tactical_plan_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_tactical_plan_versions add constraint match_tactical_plan_versions_saved_by_fkey FOREIGN KEY (saved_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_substitution_versions add constraint match_substitution_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_substitution_versions add constraint match_substitution_versions_saved_by_fkey FOREIGN KEY (saved_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_timeline_order_versions add constraint match_timeline_order_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_timeline_order_versions add constraint match_timeline_order_versions_saved_by_fkey FOREIGN KEY (saved_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_result_versions add constraint match_result_versions_confirmed_by_fkey FOREIGN KEY (confirmed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_result_versions add constraint match_result_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_finalized_by_fkey FOREIGN KEY (finalized_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_lineup_version_id_fkey FOREIGN KEY (lineup_version_id) REFERENCES match_lineup_versions(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_result_version_id_fkey FOREIGN KEY (result_version_id) REFERENCES match_result_versions(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_substitution_version_id_fkey FOREIGN KEY (substitution_version_id) REFERENCES match_substitution_versions(id) ON DELETE RESTRICT;
alter table public.match_game_finalizations add constraint match_game_finalizations_timeline_order_version_id_fkey FOREIGN KEY (timeline_order_version_id) REFERENCES match_timeline_order_versions(id) ON DELETE RESTRICT;
alter table public.match_game_reopenings add constraint match_game_reopenings_finalization_id_match_id_fkey FOREIGN KEY (finalization_id, match_id) REFERENCES match_game_finalizations(id, match_id) ON DELETE RESTRICT;
alter table public.match_game_reopenings add constraint match_game_reopenings_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_game_reopenings add constraint match_game_reopenings_reopened_by_fkey FOREIGN KEY (reopened_by) REFERENCES profiles(id) ON DELETE RESTRICT;
alter table public.match_assessment_versions add constraint match_assessment_versions_finalization_id_match_id_fkey FOREIGN KEY (finalization_id, match_id) REFERENCES match_game_finalizations(id, match_id) ON DELETE RESTRICT;
alter table public.match_assessment_versions add constraint match_assessment_versions_match_id_fkey FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT;
alter table public.match_assessment_versions add constraint match_assessment_versions_saved_by_fkey FOREIGN KEY (saved_by) REFERENCES profiles(id) ON DELETE RESTRICT;

-- Sicurezza a livello di riga (RLS)

alter table public.audit_logs enable row level security;
alter table public.categories enable row level security;
alter table public.competitions enable row level security;
alter table public.evaluation_criteria enable row level security;
alter table public.evaluation_templates enable row level security;
alter table public.exercise_library enable row level security;
alter table public.formation_positions enable row level security;
alter table public.formations enable row level security;
alter table public.injuries enable row level security;
alter table public.match_assessment_versions enable row level security;
alter table public.match_callup_changes enable row level security;
alter table public.match_convocations enable row level security;
alter table public.match_events enable row level security;
alter table public.match_game_changes enable row level security;
alter table public.match_game_finalizations enable row level security;
alter table public.match_game_reopenings enable row level security;
alter table public.match_lineup_versions enable row level security;
alter table public.match_lineups enable row level security;
alter table public.match_result_versions enable row level security;
alter table public.match_substitution_versions enable row level security;
alter table public.match_substitutions enable row level security;
alter table public.match_tactical_plan_versions enable row level security;
alter table public.match_team_evaluations enable row level security;
alter table public.match_timeline_order_versions enable row level security;
alter table public.matches enable row level security;
alter table public.measurements enable row level security;
alter table public.media_files enable row level security;
alter table public.notifications enable row level security;
alter table public.people enable row level security;
alter table public.phv_measurements enable row level security;
alter table public.player_evaluation_scores enable row level security;
alter table public.player_evaluations enable row level security;
alter table public.player_history_shares enable row level security;
alter table public.player_match_stats enable row level security;
alter table public.player_registrations enable row level security;
alter table public.player_transfers enable row level security;
alter table public.players enable row level security;
alter table public.profiles enable row level security;
alter table public.role_definitions enable row level security;
alter table public.role_instructions enable row level security;
alter table public.scouting_reports enable row level security;
alter table public.season_players enable row level security;
alter table public.seasons enable row level security;
alter table public.squads enable row level security;
alter table public.staff_assignments enable row level security;
alter table public.team_memberships enable row level security;
alter table public.teams enable row level security;
alter table public.training_attendance enable row level security;
alter table public.training_attendance_closure_rows enable row level security;
alter table public.training_attendance_closures enable row level security;
alter table public.training_exercises enable row level security;
alter table public.training_participants enable row level security;
alter table public.trainings enable row level security;
alter table public.vam_tests enable row level security;

-- Policy di lettura (le scritture avvengono solo tramite funzioni)

create policy categories_read on public.categories for select to authenticated using (true);

create policy profiles_read_self on public.profiles for select to authenticated using ((id = ( SELECT auth.uid() AS uid)));

create policy seasons_read_member on public.seasons for select to authenticated using ((EXISTS ( SELECT 1
   FROM team_memberships m
  WHERE ((m.team_id = seasons.team_id) AND (m.profile_id = ( SELECT auth.uid() AS uid)) AND m.is_active AND (m.joined_at <= now()) AND ((m.left_at IS NULL) OR (m.left_at > now()))))));

create policy squads_read_member on public.squads for select to authenticated using ((EXISTS ( SELECT 1
   FROM team_memberships m
  WHERE ((m.team_id = squads.team_id) AND (m.profile_id = ( SELECT auth.uid() AS uid)) AND m.is_active AND (m.joined_at <= now()) AND ((m.left_at IS NULL) OR (m.left_at > now()))))));

create policy assignments_read_self on public.staff_assignments for select to authenticated using ((EXISTS ( SELECT 1
   FROM team_memberships m
  WHERE ((m.id = staff_assignments.membership_id) AND (m.profile_id = ( SELECT auth.uid() AS uid)) AND m.is_active AND (m.joined_at <= now()) AND ((m.left_at IS NULL) OR (m.left_at > now()))))));

create policy memberships_read_self on public.team_memberships for select to authenticated using ((profile_id = ( SELECT auth.uid() AS uid)));

create policy teams_read_member on public.teams for select to authenticated using ((EXISTS ( SELECT 1
   FROM team_memberships m
  WHERE ((m.team_id = teams.id) AND (m.profile_id = ( SELECT auth.uid() AS uid)) AND m.is_active AND (m.joined_at <= now()) AND ((m.left_at IS NULL) OR (m.left_at > now()))))));

-- Trigger

create trigger freeze_match_substitutions before update on public.matches for each row execute function app_private.freeze_match_substitutions();
create trigger freeze_match_tactical_plan before update on public.matches for each row execute function app_private.freeze_match_tactical_plan();
create trigger set_updated_at before update on public.matches for each row execute function set_updated_at();
create trigger set_updated_at before update on public.media_files for each row execute function set_updated_at();
create trigger set_updated_at before update on public.people for each row execute function set_updated_at();
create trigger set_updated_at before update on public.players for each row execute function set_updated_at();
create trigger set_updated_at before update on public.profiles for each row execute function set_updated_at();
create trigger set_updated_at before update on public.season_players for each row execute function set_updated_at();
create trigger validate_season_registration before insert or update on public.season_players for each row execute function app_private.validate_season_registration();
create trigger set_updated_at before update on public.seasons for each row execute function set_updated_at();
create trigger set_updated_at before update on public.squads for each row execute function set_updated_at();
create trigger set_updated_at before update on public.staff_assignments for each row execute function set_updated_at();
create trigger set_updated_at before update on public.team_memberships for each row execute function set_updated_at();
create trigger set_updated_at before update on public.teams for each row execute function set_updated_at();
create trigger protect_initialized_training_date before update on public.trainings for each row execute function app_private.protect_initialized_training_date();
create trigger set_updated_at before update on public.trainings for each row execute function set_updated_at();

-- =====================  FUNZIONI app_private  =====================

CREATE OR REPLACE FUNCTION app_private.assessment_rating(p_value jsonb)
 RETURNS numeric
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
declare v_text text;v_rating numeric;
begin
 if p_value is null or jsonb_typeof(p_value)='null' then return null;end if;
 if jsonb_typeof(p_value) not in ('number','string') then raise exception 'Voto non valido' using errcode='22023';end if;
 v_text:=trim(p_value #>> '{}');if v_text='' then return null;end if;
 v_text:=replace(v_text,',','.');
 if length(v_text)>10 or v_text!~'^[0-9]{1,2}([.][0-9]{1,2})?$' then raise exception 'Voto da 1 a 10, con eventuale mezzo punto' using errcode='22023';end if;
 v_rating:=v_text::numeric;
 if v_rating<1 or v_rating>10 or v_rating*2<>trunc(v_rating*2) then raise exception 'Voto da 1 a 10, con eventuale mezzo punto (es. 6,5)' using errcode='22023';end if;
 return v_rating;
end $function$;

CREATE OR REPLACE FUNCTION app_private.attendance_close_issues(p_training uuid)
 RETURNS text[]
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;issues text[]:=array[]::text[];
begin
 select * into strict t from public.trainings where id=p_training;
 if t.attendance_initialized_at is null then issues:=array_append(issues,'Prepara prima il registro dei partecipanti.');end if;
 if t.session_status<>'completed' then issues:=array_append(issues,'Imposta la seduta come Svolta prima di chiudere il registro.');end if;
 if t.end_time is null or t.training_date+t.end_time>now() at time zone 'Europe/Rome' then issues:=array_append(issues,'Servono data e ora di fine già trascorse.');end if;
 if not exists(select 1 from public.training_participants where training_id=t.id) then issues:=array_append(issues,'Il registro non ha partecipanti previsti.');end if;
 if exists(select 1 from public.training_participants p where p.training_id=t.id and not exists(
 select 1 from app_private.training_eligible_players(t.id) e where e.season_player_id=p.season_player_id and e.registration_id=p.registration_id))
 or exists(select 1 from app_private.training_eligible_players(t.id) e where not exists(
 select 1 from public.training_participants p where p.training_id=t.id and p.season_player_id=e.season_player_id and p.registration_id=e.registration_id)) then
 issues:=array_append(issues,'Partecipanti e rosa alla data della seduta non coincidono: serve riconciliazione autorizzata.');end if;
 if exists(select 1 from public.training_participants p left join public.training_attendance a
 on a.participant_id=p.id and a.training_id=p.training_id and a.player_id=p.player_id
 where p.training_id=t.id and (a.id is null or a.status is null or a.status not in ('present','late','absent','excused','injured'))) then
 issues:=array_append(issues,'Registra e salva uno stato per tutti i partecipanti.');end if;
 if exists(select 1 from public.training_attendance a where a.training_id=t.id and not exists(
 select 1 from public.training_participants p where p.id=a.participant_id and p.training_id=t.id and p.player_id=a.player_id)) then
 issues:=array_append(issues,'Sono presenti righe non collegate ai partecipanti: serve verifica amministrativa.');end if;
 return issues;
end $function$;

CREATE OR REPLACE FUNCTION app_private.complete_player_transfer(p_source_registration uuid, p_destination_team uuid, p_effective_on date, p_operator text, p_reason text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r public.player_registrations%rowtype; pl public.players%rowtype;
 pe public.people%rowtype; v_person uuid; v_player uuid; v_reg uuid; v_transfer uuid;
 v_identity uuid; v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 if p_effective_on is distinct from v_today then raise exception 'MVP: trasferimento solo con efficacia oggi; niente retrodatazioni o programmazione'; end if;
 if nullif(trim(p_operator),'') is null or nullif(trim(p_reason),'') is null then raise exception 'Operatore e motivazione obbligatori'; end if;
 -- Serializza trasferimenti e associazioni per identità.
 select athlete_identity_id into strict v_identity from public.player_registrations where id=p_source_registration;
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 select * into strict r from public.player_registrations where id=p_source_registration for update;
 if r.status<>'confirmed' or r.valid_to is not null or r.valid_from>=p_effective_on then
 raise exception 'Appartenenza già chiusa, non valida o iniziata oggi: revisione manuale necessaria'; end if;
 if r.team_id=p_destination_team then raise exception 'La destinazione deve essere una società diversa'; end if;
 perform 1 from public.teams where id=p_destination_team;
 if not found then raise exception 'Società destinazione inesistente'; end if;
 -- I collegamenti account/player vanno trasferiti con un flusso dedicato: fail closed.
 if exists(select 1 from public.profiles where player_id=r.player_id) then
 raise exception 'Account collegato al giocatore: occorre prima implementare il trasferimento delle autorizzazioni account'; end if;
 select * into strict pl from public.players where id=r.player_id;
 select * into strict pe from public.people where id=pl.person_id;
 update public.player_registrations set valid_to=p_effective_on where id=r.id;
 update public.season_players set status='left',left_on=p_effective_on-1 where registration_id=r.id;
 -- Nuova scheda locale: solo dati anagrafici minimi e piede, non contatti/note/media/salute.
 insert into public.people(team_id,first_name,last_name,birth_date,gender,nationality)
 values(p_destination_team,pe.first_name,pe.last_name,pe.birth_date,pe.gender,pe.nationality) returning id into v_person;
 insert into public.players(person_id,team_id,athlete_identity_id,preferred_foot,is_active)
 values(v_person,p_destination_team,r.athlete_identity_id,pl.preferred_foot,true) returning id into v_player;
 insert into public.player_registrations(athlete_identity_id,player_id,team_id,valid_from,origin)
 values(r.athlete_identity_id,v_player,p_destination_team,p_effective_on,'transfer') returning id into v_reg;
 insert into public.player_transfers(athlete_identity_id,source_registration_id,destination_team_id,
 destination_registration_id,effective_on,administrative_actor,reason)
 values(r.athlete_identity_id,r.id,p_destination_team,v_reg,p_effective_on,trim(p_operator),trim(p_reason)) returning id into v_transfer;
 return v_transfer;
end $function$;

CREATE OR REPLACE FUNCTION app_private.freeze_match_substitutions()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.match_substitution_versions%rowtype;
begin
 if old.game_initialized_at is null and new.game_initialized_at is not null then
  if new.active_substitution_version_id is null then new.game_substitutions_snapshot:=null;
  else
   select * into strict v from public.match_substitution_versions where id=new.active_substitution_version_id and match_id=new.id and action='save';
   if v.snapshot->>'lineup_version_id' is distinct from new.active_lineup_version_id::text then
    raise exception 'Sostituzioni riferite a una vecchia formazione: aggiorna e salva oppure azzera' using errcode='22023';end if;
   new.game_substitutions_snapshot:=jsonb_build_object('version_id',v.id,'substitutions',v.substitutions,'snapshot',v.snapshot);
  end if;
 elsif old.game_initialized_at is not null and new.game_initialized_at is null then
  new.game_substitutions_snapshot:=null;
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION app_private.freeze_match_tactical_plan()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.match_tactical_plan_versions%rowtype;
begin
 if old.game_initialized_at is null and new.game_initialized_at is not null then
  if new.active_tactical_plan_version_id is null then new.game_tactical_plan_snapshot:=null;
  else
   select * into strict v from public.match_tactical_plan_versions where id=new.active_tactical_plan_version_id and match_id=new.id and action='save';
   if v.lineup_version_id is distinct from new.active_lineup_version_id then
    raise exception 'Piano piazzati/capitano riferito a una vecchia formazione: aggiorna e salva oppure azzera il piano' using errcode='22023';end if;
   new.game_tactical_plan_snapshot:=jsonb_build_object('version_id',v.id,'plan',v.plan,'snapshot',v.snapshot);
  end if;
 elsif old.game_initialized_at is not null and new.game_initialized_at is null then
  new.game_tactical_plan_snapshot:=null;
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION app_private.game_init_issues(p_match uuid)
 RETURNS text[]
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;issues text[]:=array[]::text[];
begin
 select * into strict m from public.matches where id=p_match;
 if m.status not in ('scheduled','postponed','played') then issues:=array_append(issues,'Partita annullata o stato non supportato.');end if;
 if m.match_date is null or m.kickoff_time is null or
 m.match_date+m.kickoff_time+make_interval(mins=>2*m.half_duration_minutes+m.extra_time_1+m.extra_time_2)>now() at time zone 'Europe/Rome' then
 issues:=array_append(issues,'La fine teorica della partita non è ancora trascorsa.');end if;
 if m.active_lineup_version_id is null then issues:=array_append(issues,'Salva prima una formazione iniziale, anche in bozza.');end if;
 if not exists(select 1 from public.match_convocations where match_id=m.id and is_active) then issues:=array_append(issues,'Salva prima i convocati.');end if;
 if exists(select 1 from public.match_convocations c where c.match_id=m.id and c.is_active and not exists(
 select 1 from app_private.match_eligible_players(m.id) e where e.player_id=c.player_id)) then issues:=array_append(issues,'Un convocato non è compatibile con la data partita: correggi la preparazione.');end if;
 if exists(select 1 from public.match_events where match_id=m.id)
 or exists(select 1 from public.match_substitutions where match_id=m.id)
 or exists(select 1 from public.player_match_stats where match_id=m.id) then issues:=array_append(issues,'Dati gara pregressi già presenti: revisione amministrativa necessaria.');end if;
 return issues;
end $function$;

CREATE OR REPLACE FUNCTION app_private.lock_attendance_identities(p_training uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 -- Stesso ordine identità prima di leggere appartenenze, per coordinarsi coi trasferimenti.
 perform i.id from app_private.athlete_identities i
 where exists(select 1 from public.players p join public.season_players sp on sp.player_id=p.id
 join public.trainings t on t.season_id=sp.season_id where t.id=p_training and p.athlete_identity_id=i.id)
 order by i.id for share;
end $function$;

CREATE OR REPLACE FUNCTION app_private.lock_match_cards(p_match uuid)
 RETURNS matches
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Cartellini non autorizzati' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Consuntivo non modificabile' using errcode='22023';end if;
 return m;
end $function$;

CREATE OR REPLACE FUNCTION app_private.lock_match_game(p_match uuid)
 RETURNS matches
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Gestione gara non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Consuntivo non modificabile' using errcode='22023';end if;
 return m;
end $function$;

CREATE OR REPLACE FUNCTION app_private.lock_training_exercises(p_training uuid)
 RETURNS trainings
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;
begin
 select * into t from public.trainings where id=p_training for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Gestione esercizi non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 if t.session_status<>'scheduled' or t.attendance_finalized_at is not null then raise exception 'Modifica consentita solo su seduta programmata con registro aperto' using errcode='22023';end if;
 return t;
end $function$;

CREATE OR REPLACE FUNCTION app_private.match_eligible_players(p_match uuid)
 RETURNS TABLE(season_player_id uuid, player_id uuid, registration_id uuid, display_name text, primary_role_code text, position_group text, default_shirt integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select sp.id,pl.id,r.id,pe.last_name||' '||pe.first_name,pr.code,pr.position_group,sp.shirt_number
 from public.matches m join public.seasons s on s.id=m.season_id and s.team_id=m.team_id
 join public.season_players sp on sp.season_id=s.id
 join public.players pl on pl.id=sp.player_id and pl.team_id=m.team_id
 join public.people pe on pe.id=pl.person_id and pe.team_id=m.team_id
 join public.player_registrations r on r.id=sp.registration_id and r.player_id=pl.id and r.team_id=m.team_id
 left join public.role_definitions pr on pr.id=sp.role_id and (pr.team_id=m.team_id or (pr.team_id is null and pr.is_system))
 where m.id=p_match and r.status='confirmed'
 and daterange(r.valid_from,r.valid_to,'[)') @> m.match_date
 and (sp.joined_on is null or sp.joined_on<=m.match_date)
 and (sp.left_on is null or sp.left_on>=m.match_date)
 and (s.start_date is null or s.start_date<=m.match_date)
 and (s.end_date is null or s.end_date>=m.match_date);
$function$;

CREATE OR REPLACE FUNCTION app_private.match_has_play_records(p_match uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.match_lineups where match_id=p_match and is_active)
 or exists(select 1 from public.matches where id=p_match and active_lineup_version_id is not null)
 or app_private.match_has_result_records(p_match);
$function$;

CREATE OR REPLACE FUNCTION app_private.match_has_records(p_match uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.match_convocations where match_id=p_match and is_active)
 or app_private.match_has_play_records(p_match);
$function$;

CREATE OR REPLACE FUNCTION app_private.match_has_result_records(p_match uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.matches where id=p_match and game_initialized_at is not null)
 or exists(select 1 from public.match_events where match_id=p_match)
 or exists(select 1 from public.match_substitutions where match_id=p_match)
 or exists(select 1 from public.player_match_stats where match_id=p_match)
 or exists(select 1 from public.player_evaluations where match_id=p_match)
 or exists(select 1 from public.match_team_evaluations where match_id=p_match);
$function$;

CREATE OR REPLACE FUNCTION app_private.photo_allowed(p_context uuid, p_write boolean)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select 1 from public.season_players sp
 join public.seasons s on s.id=sp.season_id
 join public.players pl on pl.id=sp.player_id and pl.team_id=s.team_id
 join public.player_registrations r on r.id=sp.registration_id and r.player_id=pl.id and r.team_id=s.team_id
 where sp.id=p_context and app_private.roster_allowed(s.id,p_write)
 and (not p_write or (r.status='confirmed' and
 daterange(r.valid_from,r.valid_to,'[)') @> (now() at time zone 'Europe/Rome')::date)));
$function$;

CREATE OR REPLACE FUNCTION app_private.protect_initialized_training_date()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if old.attendance_initialized_at is not null and new.training_date is distinct from old.training_date then
 raise exception 'Data bloccata dopo preparazione del registro: serve riconciliazione autorizzata' using errcode='22023';end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION app_private.resolve_match_timeline(p_match uuid, p_timeline jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v public.match_timeline_order_versions%rowtype;groups jsonb;result jsonb;valid boolean;
begin
 select * into strict m from public.matches where id=p_match;
 groups:=app_private.timeline_groups(m.id);
 if jsonb_array_length(groups)=0 then return jsonb_build_object('timeline',p_timeline,'issues','[]'::jsonb);end if;
 select * into v from public.match_timeline_order_versions where id=m.active_timeline_order_version_id and match_id=m.id;
 valid:=v.id is not null and v.game_revision=m.game_revision;
 if not valid then return jsonb_build_object('timeline',p_timeline,'issues',jsonb_build_array('Eventi nello stesso minuto: conferma l’ordine nel pannello Ordine eventi. Se hai modificato il consuntivo, confermalo di nuovo.'));end if;
 select coalesce(jsonb_agg(t.x order by (t.x->>'period')::int,((t.x->>'period_minute')::int+(t.x->>'extra_minute')::int),
 coalesce((select o.n from jsonb_array_elements_text(v.orders->((t.x->>'period')||':'||(t.x->>'period_minute')||':'||(t.x->>'extra_minute'))) with ordinality o(ref,n)
 where o.ref=t.x->>'event_ref'),t.n)),'[]'::jsonb) into result from jsonb_array_elements(p_timeline) with ordinality t(x,n);
 return jsonb_build_object('timeline',result,'issues','[]'::jsonb);
end $function$;

CREATE OR REPLACE FUNCTION app_private.roster_allowed(p_season uuid, p_write boolean)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists (
  select 1 from public.seasons s
  join public.team_memberships m on m.team_id=s.team_id
  join public.profiles p on p.id=m.profile_id
  where s.id=p_season and m.profile_id=auth.uid() and p.is_active
    and m.is_active and m.joined_at<=now() and (m.left_at is null or m.left_at>now())
    and (
      m.organization_role in ('club_admin','technical_director')
      or (m.organization_role='staff' and exists (
        select 1 from public.staff_assignments a
        where a.membership_id=m.id and a.team_id=s.team_id and a.season_id=s.id
          and a.is_active
          and a.starts_on <= (now() at time zone 'Europe/Rome')::date
          and (a.ends_on is null or a.ends_on >= (now() at time zone 'Europe/Rome')::date)
          and (not p_write or a.staff_role='head_coach')
      ))
    )
 );
$function$;

CREATE OR REPLACE FUNCTION app_private.timeline_groups(p_match uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 with events as(
 select e.period as period,e.period_minute as local,e.extra_minute as extra,2 as rank,coalesce(e.sequence_no,0) as seq,
 'g:'||e.id::text as ref,
 (case when e.goal_kind='own_goal' then 'Autogol' when e.goal_kind='penalty' then 'Rigore segnato' else 'Gol' end)||' · '||
 (case when e.team_side='own' then 'a favore' else 'subito' end)||' · '||coalesce(e.scorer_name,'autore non indicato') as label
 from public.match_events e where e.match_id=p_match and e.event_type='goal' and e.archived_at is null
 union all
 select e.card_period,e.card_period_minute,e.card_extra_minute,0,coalesce(e.card_sequence_no,0),'c:'||e.id::text,
 (case when e.card_kind='second_yellow' then 'Seconda ammonizione — espulsione' when e.card_kind='red' then 'Rosso diretto' else 'Ammonizione' end)||' · '||coalesce(e.scorer_name,'giocatore non indicato')
 from public.match_events e where e.match_id=p_match and e.event_type='card' and e.team_side='own' and e.card_archived_at is null
 union all
 select (x->>'period')::int,(x->>'period_minute')::int,(x->>'extra_minute')::int,1,n,
 's:'||coalesce(x->>'id','legacy:'||n::text),'Cambio · '||coalesce(x->>'out_name','uscente')||' → '||coalesce(x->>'in_name','entrante')
 from public.matches m join public.match_substitution_versions v on v.id=m.active_substitution_version_id and v.match_id=m.id
 cross join lateral jsonb_array_elements(v.substitutions) with ordinality t(x,n)
 where m.id=p_match
 ), groups as(
 select period,local,extra,period::text||':'||local::text||':'||extra::text as group_key,
 jsonb_agg(jsonb_build_object('ref',ref,'label',label) order by rank,seq,ref) as items,
 bool_and(ref not like 's:legacy:%') as stable_refs
 from events where period is not null and local is not null and extra is not null
 group by period,local,extra having count(*)>1
 )
 select coalesce(jsonb_agg(jsonb_build_object('key',group_key,'period',period,'period_minute',local,'extra_minute',extra,'events',items,'stable_refs',stable_refs)
 order by period,local+extra,group_key),'[]'::jsonb) from groups;
$function$;

CREATE OR REPLACE FUNCTION app_private.training_eligible_players(p_training uuid)
 RETURNS TABLE(season_player_id uuid, player_id uuid, registration_id uuid, display_name text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select sp.id,pl.id,r.id,pe.last_name||' '||pe.first_name
 from public.trainings t join public.seasons s on s.id=t.season_id and s.team_id=t.team_id
 join public.season_players sp on sp.season_id=s.id
 join public.players pl on pl.id=sp.player_id and pl.team_id=t.team_id
 join public.people pe on pe.id=pl.person_id and pe.team_id=t.team_id
 join public.player_registrations r on r.id=sp.registration_id and r.player_id=pl.id and r.team_id=t.team_id
 where t.id=p_training and r.status='confirmed'
 and daterange(r.valid_from,r.valid_to,'[)') @> t.training_date
 and (sp.joined_on is null or sp.joined_on<=t.training_date)
 and (sp.left_on is null or sp.left_on>=t.training_date)
 and (s.start_date is null or s.start_date<=t.training_date)
 and (s.end_date is null or s.end_date>=t.training_date);
$function$;

CREATE OR REPLACE FUNCTION app_private.validate_season_registration()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_r public.player_registrations%rowtype; v_s public.seasons%rowtype;
begin
 select * into strict v_r from public.player_registrations where id=new.registration_id;
 select * into strict v_s from public.seasons where id=new.season_id;
 if v_r.player_id<>new.player_id or v_r.team_id<>v_s.team_id or v_r.status<>'confirmed' then
   raise exception 'Appartenenza incompatibile con rosa e società';
 end if;
 if not (daterange(v_r.valid_from,v_r.valid_to,'[)') && daterange(v_s.start_date,v_s.end_date,'[]')) then
   raise exception 'Appartenenza e stagione non si sovrappongono';
 end if;
 return new;
end $function$;

CREATE OR REPLACE FUNCTION app_private.validate_training_session(p_season uuid, p_date date, p_start time without time zone, p_end time without time zone, p_status text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare s public.seasons%rowtype;
begin
 select * into strict s from public.seasons where id=p_season;
 if p_date is null or p_start is null then raise exception 'Data e ora inizio obbligatorie' using errcode='22023';end if;
 if (s.start_date is not null and p_date<s.start_date) or (s.end_date is not null and p_date>s.end_date) then raise exception 'Data fuori dalla stagione' using errcode='22023';end if;
 if p_end is not null and p_end<=p_start then raise exception 'Fine successiva a inizio; sedute a cavallo di mezzanotte non supportate in questa fase' using errcode='22023';end if;
 if p_status is null or p_status not in ('scheduled','completed','cancelled') then raise exception 'Stato non valido' using errcode='22023';end if;
 if p_status='completed' and (p_end is null or p_date+p_end>now() at time zone 'Europe/Rome') then
 raise exception 'Per segnare svolta servono data e fine non future' using errcode='22023';end if;
end $function$;


-- =====================  FUNZIONI public (API dell'app)  =====================

CREATE OR REPLACE FUNCTION public.competition_create(p_season_id uuid, p_name text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_id uuid;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Competizione non autorizzata' using errcode='42501';end if;
 if nullif(trim(p_name),'') is null or length(trim(p_name))>120 then raise exception 'Nome obbligatorio, massimo 120 caratteri' using errcode='22023';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 perform 1 from public.seasons where id=p_season_id for update;
 select id into v_id from public.competitions where season_id=p_season_id and team_id=v_team and lower(trim(name))=lower(trim(p_name));
 if found then return v_id;end if;
 if (select count(*) from public.competitions where season_id=p_season_id)>=100 then raise exception 'Massimo 100 competizioni per stagione' using errcode='22023';end if;
 insert into public.competitions(team_id,season_id,name) values(v_team,p_season_id,trim(p_name)) returning id into v_id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.exercise_library_add_to_session(p_training_id uuid, p_library_id uuid, p_expected_revision bigint, p_template_version bigint, p_request_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;l public.exercise_library%rowtype;e public.training_exercises%rowtype;
 v_payload jsonb;v_id uuid;v_order integer;
begin
 t:=app_private.lock_training_exercises(p_training_id);
 if p_request_id is null then raise exception 'ID richiesta obbligatorio' using errcode='22023';end if;
 v_payload:=jsonb_build_object('library_id',p_library_id,'template_version',p_template_version);
 select * into e from public.training_exercises where create_request_id=p_request_id;
 if found then
  if e.training_id<>t.id or e.create_payload is distinct from v_payload or e.archived_at is not null then raise exception 'Richiesta già utilizzata' using errcode='22023';end if;
  return e.id;
 end if;
 if t.exercises_revision is distinct from p_expected_revision then raise exception 'Programma cambiato. Chiudi la libreria e ricarica gli esercizi' using errcode='PT409';end if;
 select * into l from public.exercise_library where id=p_library_id and team_id=t.team_id and archived_at is null for share;
 if not found then raise exception 'Modello non disponibile nella società' using errcode='42501';end if;
 if l.template_version is distinct from p_template_version then raise exception 'Modello cambiato: ricarica la libreria' using errcode='PT409';end if;
 if l.duration_minutes is null or l.duration_minutes not between 1 and 480 then raise exception 'Modello con durata non valida' using errcode='22023';end if;
 if (select count(*) from public.training_exercises where training_id=t.id and archived_at is null)>=50 then raise exception 'Massimo 50 esercizi per seduta' using errcode='22023';end if;
 select coalesce(max(sort_order),-1)+1 into v_order from public.training_exercises where training_id=t.id and archived_at is null;
 insert into public.training_exercises(training_id,exercise_library_id,source_library_version,title,description,purpose,num_players,duration_minutes,material,space_required,sort_order,create_request_id,create_payload)
 values(t.id,l.id,l.template_version,l.title,l.description,l.purpose,l.num_players,l.duration_minutes,l.material,l.space_required,v_order,p_request_id,v_payload) returning id into v_id;
 update public.trainings set exercises_revision=exercises_revision+1 where id=t.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.exercise_library_archive(p_training_id uuid, p_library_id uuid, p_template_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;
begin
 select * into t from public.trainings where id=p_training_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Archiviazione non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 update public.exercise_library set archived_at=now(),template_version=template_version+1
 where id=p_library_id and team_id=t.team_id and template_version=p_template_version and archived_at is null;
 if not found then raise exception 'Modello non disponibile o cambiato. Ricarica' using errcode='PT409';end if;
end $function$;

CREATE OR REPLACE FUNCTION public.exercise_library_list(p_training_id uuid, p_query text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;result jsonb;
begin
 select * into t from public.trainings where id=p_training_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,false) then raise exception 'Libreria non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 if length(coalesce(p_query,''))>100 then raise exception 'Ricerca troppo lunga' using errcode='22023';end if;
 with limited as (
 select l.* from public.exercise_library l where l.team_id=t.team_id and l.archived_at is null
 and (coalesce(trim(p_query),'')='' or position(lower(trim(p_query)) in lower(l.title||' '||coalesce(l.category,'')||' '||coalesce(l.purpose,'')))>0)
 order by l.title,l.id limit 101
 ), numbered as(select l.*,row_number() over(order by title,id) n from limited l)
 select jsonb_build_object('can_manage',app_private.roster_allowed(t.season_id,true),
 'has_more',count(*)>100,'items',coalesce(jsonb_agg(jsonb_build_object(
 'id',id,'title',title,'description',description,'purpose',purpose,'category',category,
 'duration_minutes',duration_minutes,'num_players',num_players,'material',material,
 'space_required',space_required,'template_version',template_version) order by title,id) filter(where n<=100),'[]'::jsonb)) into result from numbered;
 return result;
end $function$;

CREATE OR REPLACE FUNCTION public.exercise_library_save_from_session(p_training_id uuid, p_exercise_id uuid, p_request_id uuid, p_title text, p_category text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;e public.training_exercises%rowtype;l public.exercise_library%rowtype;v_id uuid;v_payload jsonb;
begin
 select * into t from public.trainings where id=p_training_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Salvataggio libreria non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 if p_request_id is null or nullif(trim(p_title),'') is null or length(p_title)>120 or length(coalesce(p_category,''))>80 then raise exception 'Titolo obbligatorio (120 caratteri), categoria massimo 80' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(p_request_id::text,0));
 v_payload:=jsonb_build_object('training',t.id,'exercise',p_exercise_id,'title',trim(p_title),'category',nullif(trim(p_category),''));
 select * into l from public.exercise_library where create_request_id=p_request_id;
 if found then
  if l.team_id<>t.team_id or l.created_by is distinct from auth.uid() or l.create_payload is distinct from v_payload then raise exception 'Richiesta già utilizzata' using errcode='22023';end if;
  return l.id;
 end if;
 select * into e from public.training_exercises where id=p_exercise_id and training_id=t.id and archived_at is null;
 if not found then raise exception 'Esercizio non disponibile' using errcode='42501';end if;
 if e.duration_minutes is null or e.duration_minutes not between 1 and 480 then raise exception 'Verificare la durata dell’esercizio prima di salvarlo' using errcode='22023';end if;
 perform 1 from public.teams where id=t.team_id for update;
 if (select count(*) from public.exercise_library where team_id=t.team_id and archived_at is null)>=500 then raise exception 'Limite 500 modelli attivi per società' using errcode='22023';end if;
 insert into public.exercise_library(team_id,title,description,purpose,category,duration_minutes,num_players,material,space_required,created_by,create_request_id,create_payload)
 values(t.team_id,trim(p_title),e.description,e.purpose,nullif(trim(p_category),''),e.duration_minutes,e.num_players,e.material,e.space_required,auth.uid(),p_request_id,v_payload)
 returning id into v_id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_assessment_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_match public.matches%rowtype;v_final public.match_game_finalizations%rowtype;v_saved public.match_assessment_versions%rowtype;v_current boolean;v_history jsonb;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,false) then raise exception 'Valutazioni non autorizzate' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 select ff.* into v_final from public.match_game_finalizations ff where ff.id=v_match.active_game_finalization_id and ff.match_id=v_match.id;
 select av.* into v_saved from public.match_assessment_versions av where av.id=v_match.active_assessment_version_id and av.match_id=v_match.id;
 v_current:=v_saved.id is not null and v_match.game_finalized_at is not null and v_saved.finalization_id=v_match.active_game_finalization_id;
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select av.id,av.revision,av.finalization_id,av.saved_at from public.match_assessment_versions av where av.match_id=v_match.id order by av.revision desc limit 10)h;
 return jsonb_build_object('revision',v_match.assessment_revision,'finalization_id',v_match.active_game_finalization_id,
 'finalized',v_match.game_finalized_at is not null,'players',coalesce(v_final.preview_snapshot->'rows','[]'::jsonb),
 'current',case when v_current then v_saved.payload else null end,'stale',v_saved.id is not null and not v_current,
 'can_manage',app_private.roster_allowed(v_match.season_id,true) and v_match.game_finalized_at is not null and v_final.id is not null,
 'history',v_history,'scale','Voti facoltativi da 1 a 10, anche mezzi punti. Campo vuoto = senza voto, non zero.');
end $function$;

CREATE OR REPLACE FUNCTION public.match_assessment_get_version(p_match_id uuid, p_version_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_match public.matches%rowtype;v_saved public.match_assessment_versions%rowtype;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,false) then raise exception 'Storico non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 select av.* into v_saved from public.match_assessment_versions av where av.id=p_version_id and av.match_id=v_match.id;
 if not found then raise exception 'Versione non disponibile' using errcode='42501';end if;
 return jsonb_build_object('revision',v_saved.revision,'saved_at',v_saved.saved_at,'finalization_id',v_saved.finalization_id,'payload',v_saved.payload);
end $function$;

CREATE OR REPLACE FUNCTION public.match_assessment_save(p_match_id uuid, p_expected_revision bigint, p_expected_finalization_id uuid, p_request_id uuid, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_match public.matches%rowtype;v_final public.match_game_finalizations%rowtype;v_previous public.match_assessment_versions%rowtype;
 v_players jsonb;v_teams jsonb;v_entry jsonb;v_source jsonb;v_normalized jsonb:='[]'::jsonb;v_team_payload jsonb:='{}'::jsonb;v_team jsonb;
 v_pid uuid;v_grade numeric;v_used boolean;v_key text;v_side text;v_text text;v_single jsonb;v_id uuid;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,true) then raise exception 'Scrittura valutazioni non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 if v_match.game_finalized_at is null or v_match.active_game_finalization_id is null then raise exception 'Finalizza prima la partita. Le valutazioni sono post-partita' using errcode='22023';end if;
 if v_match.active_game_finalization_id is distinct from p_expected_finalization_id then raise exception 'La chiusura della partita è cambiata. Ricarica le valutazioni' using errcode='PT409';end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' or p_request_id is null then raise exception 'Valutazioni o richiesta non valide' using errcode='22023';end if;
 select av.* into v_previous from public.match_assessment_versions av where av.request_id=p_request_id;
 if found then
  if v_previous.match_id=v_match.id and v_previous.saved_by=auth.uid() and v_previous.request_payload=p_data and v_previous.finalization_id=p_expected_finalization_id then return v_previous.id;end if;
  raise exception 'Richiesta già usata con altri dati' using errcode='22023';end if;
 if v_match.assessment_revision is distinct from p_expected_revision then raise exception 'Valutazioni cambiate. Ricarica prima di salvare' using errcode='PT409';end if;
 if exists(select 1 from jsonb_object_keys(p_data)t(key) where t.key not in ('players','teams')) then raise exception 'Sezione valutazione non riconosciuta' using errcode='22023';end if;
 select ff.* into strict v_final from public.match_game_finalizations ff where ff.id=p_expected_finalization_id and ff.match_id=v_match.id;
 v_players:=coalesce(p_data->'players','[]'::jsonb);v_teams:=coalesce(p_data->'teams','{}'::jsonb);
 if jsonb_typeof(v_players)<>'array' or jsonb_typeof(v_teams)<>'object' then raise exception 'Formato valutazioni non valido' using errcode='22023';end if;
 if jsonb_array_length(v_players)>200 then raise exception 'Troppe schede giocatore' using errcode='22023';end if;
 if exists(select 1 from jsonb_array_elements(v_players)t(value) where jsonb_typeof(t.value)<>'object') then raise exception 'Scheda giocatore non valida' using errcode='22023';end if;
 if (select count(distinct (t.value->>'player_id')::uuid) from jsonb_array_elements(v_players)t(value))<>jsonb_array_length(v_players) then raise exception 'Giocatore duplicato o mancante nelle schede' using errcode='22023';end if;
 for v_entry in select value from jsonb_array_elements(v_players) loop
  if exists(select 1 from jsonb_object_keys(v_entry)t(key) where t.key not in ('player_id','rating','strengths','improvements','notes')) then raise exception 'Campo giocatore non riconosciuto' using errcode='22023';end if;
  v_pid:=(v_entry->>'player_id')::uuid;
  select value into v_source from jsonb_array_elements(v_final.preview_snapshot->'rows')t(value) where t.value->>'player_id'=v_pid::text;
  if not found then raise exception 'Giocatore non presente nel consuntivo finalizzato' using errcode='22023';end if;
  v_grade:=app_private.assessment_rating(v_entry->'rating');v_used:=coalesce((v_source->>'used')::boolean,false);
  if v_grade is not null and not v_used then raise exception 'Voto numerico consentito solo a chi ha partecipato. Per la panchina puoi scrivere note senza voto' using errcode='22023';end if;
  v_single:=jsonb_build_object('player_id',v_pid,'name',v_source->>'name','shirt_number',v_source->'shirt_number','rating',v_grade);
  foreach v_key in array array['strengths','improvements','notes'] loop
   if v_entry->v_key is not null and jsonb_typeof(v_entry->v_key) not in ('string','null') then raise exception 'Nota giocatore non valida' using errcode='22023';end if;
   v_text:=nullif(trim(v_entry->>v_key),'');if length(coalesce(v_text,''))>1000 then raise exception 'Ogni campo del giocatore: massimo 1000 caratteri' using errcode='22023';end if;
   v_single:=v_single||jsonb_build_object(v_key,v_text);
  end loop;
  v_normalized:=v_normalized||jsonb_build_array(v_single);
 end loop;
 if exists(select 1 from jsonb_object_keys(v_teams)t(key) where t.key not in ('own','opponent')) then raise exception 'Squadra valutata non riconosciuta' using errcode='22023';end if;
 foreach v_side in array array['own','opponent'] loop
  v_entry:=coalesce(v_teams->v_side,'{}'::jsonb);if jsonb_typeof(v_entry)<>'object' then raise exception 'Scheda squadra non valida' using errcode='22023';end if;
  if exists(select 1 from jsonb_object_keys(v_entry)t(key) where t.key not in ('overall_rating','athletic_rating','technical_rating','tactical_rating','personality_rating','performance','strengths','improvements','notes')) then raise exception 'Campo squadra non riconosciuto' using errcode='22023';end if;
  v_single:='{}'::jsonb;
  foreach v_key in array array['overall_rating','athletic_rating','technical_rating','tactical_rating','personality_rating'] loop
   v_single:=v_single||jsonb_build_object(v_key,app_private.assessment_rating(v_entry->v_key));
  end loop;
  foreach v_key in array array['performance','strengths','improvements','notes'] loop
   if v_entry->v_key is not null and jsonb_typeof(v_entry->v_key) not in ('string','null') then raise exception 'Nota squadra non valida' using errcode='22023';end if;
   v_text:=nullif(trim(v_entry->>v_key),'');if length(coalesce(v_text,''))>2000 then raise exception 'Ogni campo squadra: massimo 2000 caratteri' using errcode='22023';end if;
   v_single:=v_single||jsonb_build_object(v_key,v_text);
  end loop;
  v_team_payload:=v_team_payload||jsonb_build_object(v_side,v_single);
 end loop;
 insert into public.match_assessment_versions(match_id,revision,finalization_id,request_id,payload,request_payload,saved_by)
 values(v_match.id,v_match.assessment_revision+1,p_expected_finalization_id,p_request_id,jsonb_build_object('players',v_normalized,'teams',v_team_payload),p_data,auth.uid()) returning id into v_id;
 -- NON cambia game_revision, game_finalized_at o le righe statistiche congelate.
 update public.matches mm set assessment_revision=assessment_revision+1,active_assessment_version_id=v_id where mm.id=v_match.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_callups_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_items jsonb;v_history jsonb;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Distinta non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 with candidates as(
 select e.season_player_id,e.player_id,e.registration_id,e.display_name as name,e.primary_role_code,e.position_group,true eligible,
 coalesce(c.is_active,false) selected,
 case when c.is_active then c.shirt_number else e.default_shirt end shirt_number
 from app_private.match_eligible_players(m.id) e
 left join public.match_convocations c on c.match_id=m.id and c.player_id=e.player_id
 union all
 select c.season_player_id,c.player_id,c.registration_id,coalesce(c.display_name_snapshot,'Convocato da verificare'),null::text,null::text,false,true,c.shirt_number
 from public.match_convocations c where c.match_id=m.id and c.is_active and not exists(
 select 1 from app_private.match_eligible_players(m.id) e where e.player_id=c.player_id)
 )
 select coalesce(jsonb_agg(to_jsonb(candidates) order by case position_group when 'goalkeeper' then 1 when 'defender' then 2 when 'midfielder' then 3 when 'forward' then 4 else 5 end,name,player_id),'[]'::jsonb)
 into v_items from candidates;
 select coalesce(jsonb_agg(to_jsonb(h) order by h.revision desc),'[]'::jsonb) into v_history from (
 select revision,changed_at,jsonb_array_length(snapshot->'players') selected_count from public.match_callup_changes where match_id=m.id order by revision desc limit 5) h;
 return jsonb_build_object('items',v_items,'revision',m.callups_revision,
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.status in ('scheduled','postponed') and not app_private.match_has_play_records(m.id),
 'meeting_date',m.convocation_date,'meeting_time',m.convocation_time,'meeting_location',m.convocation_location,'history',v_history);
end $function$;

CREATE OR REPLACE FUNCTION public.match_callups_save(p_match_id uuid, p_expected_revision bigint, p_players jsonb, p_meeting_date date, p_meeting_time time without time zone, p_meeting_location text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_entry jsonb;e record;v_number integer;v_snapshot jsonb;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Scrittura non autorizzata' using errcode='42501';end if;
 if m.status not in ('scheduled','postponed') or app_private.match_has_play_records(m.id) then raise exception 'Distinta modificabile solo su partita programmata/rinviata senza dati gara' using errcode='22023';end if;
 if m.callups_revision is distinct from p_expected_revision then raise exception 'Distinta modificata da un altro operatore. Ricarica' using errcode='PT409';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 -- Coordina eleggibilità e trasferimenti006, senza aprire ricerche fra società.
 perform i.id from app_private.athlete_identities i where exists(
 select 1 from public.players pl join public.season_players sp on sp.player_id=pl.id
 where sp.season_id=m.season_id and pl.athlete_identity_id=i.id)
 order by i.id for share;
 if p_players is null or jsonb_typeof(p_players)<>'array' then raise exception 'Elenco convocati non valido' using errcode='22023';end if;
 if jsonb_array_length(p_players)>200 then raise exception 'Massimo tecnico 200 convocati; non è un limite regolamentare' using errcode='22023';end if;
 if (select count(distinct x->>'player_id') from jsonb_array_elements(p_players) x)<>jsonb_array_length(p_players) then raise exception 'Giocatore duplicato o ID mancante' using errcode='22023';end if;
 if p_meeting_time is not null and p_meeting_date is null then raise exception 'Specifica anche la data del ritrovo' using errcode='22023';end if;
 if p_meeting_date>m.match_date or (p_meeting_date is not null and p_meeting_time is not null and m.kickoff_time is not null and p_meeting_date+p_meeting_time>m.match_date+m.kickoff_time) then raise exception 'Ritrovo successivo alla partita' using errcode='22023';end if;
 if p_meeting_time=time '24:00' or length(coalesce(p_meeting_location,''))>250 then raise exception 'Ora o luogo ritrovo non validi' using errcode='22023';end if;
 -- Controlla prima tutti i giocatori: una richiesta non valida non archivia la distinta.
 for v_entry in select value from jsonb_array_elements(p_players) loop
  perform 1 from app_private.match_eligible_players(m.id) x where x.player_id=(v_entry->>'player_id')::uuid;
  if not found then raise exception 'Un giocatore non appartiene alla rosa/società alla data partita. Deselezionalo e verifica i dati' using errcode='22023';end if;
  if nullif(v_entry->>'shirt_number','') is not null then
   if (v_entry->>'shirt_number')!~'^[0-9]{1,3}$' then raise exception 'Numero maglia da 1 a 999' using errcode='22023';end if;
   v_number:=(v_entry->>'shirt_number')::integer;
   if v_number not between 1 and 999 then raise exception 'Numero maglia da 1 a 999' using errcode='22023';end if;
  end if;
 end loop;
 if exists(select 1 from jsonb_array_elements(p_players) x where nullif(x->>'shirt_number','') is not null
 group by (x->>'shirt_number')::integer having count(*)>1) then raise exception 'Numeri maglia duplicati nella partita' using errcode='22023';end if;
 -- Disattiva prima di riassegnare i numeri, evitando conflitti nello scambio maglie.
 update public.match_convocations set is_active=false where match_id=m.id and is_active;
 for v_entry in select value from jsonb_array_elements(p_players) loop
  select * into strict e from app_private.match_eligible_players(m.id) x where x.player_id=(v_entry->>'player_id')::uuid;
  v_number:=nullif(v_entry->>'shirt_number','')::integer;
  insert into public.match_convocations(match_id,player_id,season_player_id,registration_id,display_name_snapshot,shirt_number,status,is_active)
  values(m.id,e.player_id,e.season_player_id,e.registration_id,e.display_name,v_number,'called',true)
  on conflict(match_id,player_id) do update set season_player_id=excluded.season_player_id,registration_id=excluded.registration_id,
  display_name_snapshot=excluded.display_name_snapshot,shirt_number=excluded.shirt_number,status='called',is_active=true;
 end loop;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'season_player_id',c.season_player_id,
 'registration_id',c.registration_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number) order by c.display_name_snapshot,c.player_id),'[]'::jsonb)
 into v_snapshot from public.match_convocations c where c.match_id=m.id and c.is_active;
 insert into public.match_callup_changes(match_id,revision,changed_by,snapshot)
 values(m.id,m.callups_revision+1,auth.uid(),jsonb_build_object('match_date',m.match_date,'players',v_snapshot,
 'meeting_date',p_meeting_date,'meeting_time',p_meeting_time,'meeting_location',nullif(trim(p_meeting_location),'')));
 update public.matches set callups_revision=callups_revision+1,convocation_date=p_meeting_date,convocation_time=p_meeting_time,
 convocation_location=nullif(trim(p_meeting_location),'') where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_card_archive(p_match_id uuid, p_event_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_event jsonb;
begin
 m:=app_private.lock_match_cards(p_match_id);
 if m.game_revision is distinct from p_expected_revision then raise exception 'Consuntivo modificato. Ricarica' using errcode='PT409';end if;
 update public.match_events e set card_archived_at=now() where e.id=p_event_id and e.match_id=m.id and e.event_type='card' and e.card_archived_at is null returning to_jsonb(e)-'card_payload' into v_event;
 if v_event is null then raise exception 'Cartellino non disponibile' using errcode='42501';end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot) values(m.id,m.game_revision+1,'card_archive',auth.uid(),v_event);
 update public.matches set game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_card_save(p_match_id uuid, p_event_id uuid, p_request_id uuid, p_expected_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;e public.match_events%rowtype;v_id uuid;v_kind text;v_source text;v_reason text;v_player uuid;
 v_period integer;v_local integer;v_extra integer;v_elapsed integer;v_seq bigint;v_display text;v_name text;
begin
 m:=app_private.lock_match_cards(p_match_id);
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Cartellino non valido' using errcode='22023';end if;
 if p_event_id is null then
  if p_request_id is null then raise exception 'ID richiesta obbligatorio' using errcode='22023';end if;
  select * into e from public.match_events where card_request_id=p_request_id;
  if found then
   if e.match_id<>m.id or e.created_by is distinct from auth.uid() or e.card_payload is distinct from p_data or e.card_archived_at is not null then raise exception 'Richiesta già usata' using errcode='22023';end if;
   return e.id;
  end if;
 else
  select * into e from public.match_events where id=p_event_id and match_id=m.id and event_type='card' and card_archived_at is null for update;
  if not found then raise exception 'Cartellino non disponibile' using errcode='42501';end if;
 end if;
 if m.game_revision is distinct from p_expected_revision then raise exception 'Consuntivo modificato. Ricarica' using errcode='PT409';end if;
 v_kind:=p_data->>'kind';v_source:=p_data->>'source';v_player:=nullif(p_data->>'player_id','')::uuid;
 if v_kind is null or v_kind not in ('yellow','red') then raise exception 'Cartellino non valido' using errcode='22023';end if;
 if v_source is null or v_source not in ('referee','assistant_referee','fourth_official','other') then raise exception 'Fonte non valida' using errcode='22023';end if;
 if v_player is null then raise exception 'Seleziona il giocatore ammonito/espulso' using errcode='22023';end if;
 select x->>'name' into v_name from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_player::text;
 if not found then raise exception 'Giocatore non fra i convocati fotografati' using errcode='22023';end if;
 if coalesce(p_data->>'period','')!~'^[12]$' or coalesce(p_data->>'period_minute','')!~'^[0-9]{1,2}$'
 or coalesce(p_data->>'extra_minute','')!~'^[0-9]{1,2}$' then raise exception 'Tempo/minuti non validi' using errcode='22023';end if;
 v_period:=(p_data->>'period')::integer;v_local:=(p_data->>'period_minute')::integer;v_extra:=(p_data->>'extra_minute')::integer;
 if v_local not between 0 and m.half_duration_minutes or v_extra not between 0 and 30 or (v_extra>0 and v_local<>m.half_duration_minutes) then
 raise exception 'Minuto fuori intervallo; recupero solo al termine del tempo' using errcode='22023';end if;
 v_reason:=nullif(trim(p_data->>'reason'),'');if length(coalesce(v_reason,''))>500 then raise exception 'Motivo massimo 500 caratteri' using errcode='22023';end if;
 v_elapsed:=(v_local+v_extra)*60;v_display:=case when v_extra>0 then ((v_period-1)*m.half_duration_minutes+v_local)::text||'+'||v_extra::text else ((v_period-1)*m.half_duration_minutes+v_local)::text end;
 if p_event_id is null then
  select coalesce(max(card_sequence_no),0)+1 into v_seq from public.match_events where match_id=m.id and card_period=v_period and card_period_elapsed_seconds=v_elapsed;
  insert into public.match_events(match_id,player_id,event_type,minute,extra_minute,team_side,created_by,card_kind,card_source,card_reason,card_minute,
   card_second,card_period,card_period_minute,card_extra_minute,card_period_elapsed_seconds,card_sequence_no,card_request_id,card_payload,scorer_name)
  values(m.id,v_player,'card',(v_period-1)*m.half_duration_minutes+v_local,v_extra,'own',auth.uid(),v_kind,v_source,v_reason,v_display,0,
   v_period,v_local,v_extra,v_elapsed,v_seq,p_request_id,p_data,v_name) returning id into v_id;
 else
  update public.match_events set player_id=v_player,minute=(v_period-1)*m.half_duration_minutes+v_local,extra_minute=v_extra,card_kind=v_kind,card_source=v_source,
   card_reason=v_reason,card_minute=v_display,card_period=v_period,card_period_minute=v_local,card_extra_minute=v_extra,card_period_elapsed_seconds=v_elapsed,scorer_name=v_name
  where id=p_event_id returning id into v_id;
 end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,case when p_event_id is null then 'card_create' else 'card_update' end,auth.uid(),jsonb_build_object('event_id',v_id,'data',p_data));
 update public.matches set game_revision=game_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_card_save_v2(p_match_id uuid, p_event_id uuid, p_request_id uuid, p_expected_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;previous public.match_events%rowtype;v_id uuid;v_kind text;v_player uuid;v_period int;v_elapsed int;v_sequence bigint:=9223372036854775807;v_count int;
begin
 m:=app_private.lock_match_game(p_match_id);
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Cartellino non valido' using errcode='22023';end if;
 if p_event_id is null and p_request_id is not null then
  select * into previous from public.match_events where card_request_id=p_request_id;
  if found then
   if previous.match_id<>m.id or previous.created_by is distinct from auth.uid() or previous.card_payload is distinct from p_data or previous.card_archived_at is not null then
    raise exception 'Richiesta già usata o non coerente' using errcode='22023';end if;
   return previous.id;
  end if;
 end if;
 if m.game_revision is distinct from p_expected_revision then raise exception 'Consuntivo cambiato. Ricarica' using errcode='PT409';end if;
 v_kind:=p_data->>'kind';
 if v_kind is null or v_kind not in ('yellow','red','second_yellow') then raise exception 'Tipo cartellino non valido' using errcode='22023';end if;
 if p_event_id is not null then
  select * into previous from public.match_events where id=p_event_id and match_id=m.id and event_type='card' and card_archived_at is null;
  if not found then raise exception 'Cartellino non disponibile' using errcode='42501';end if;
  v_sequence:=coalesce(previous.card_sequence_no,0);
 end if;
 -- 036: seconda ammonizione salvabile in bozza; prima/dopo si verifica nella timeline unificata, non nella sequenza locale dei cartellini.
 -- Riutilizza validazioni fonte, giocatore fotografato, minuto, nota e audit030.
 v_id:=public.match_card_save(p_match_id,p_event_id,p_request_id,p_expected_revision,
  case when v_kind='second_yellow' then p_data||jsonb_build_object('kind','yellow') else p_data end);
 if v_kind='second_yellow' then
  update public.match_events set card_kind='second_yellow',card_payload=case when p_event_id is null then p_data else card_payload end where id=v_id;
  select * into m from public.matches where id=p_match_id;
  insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
  values(m.id,m.game_revision+1,'card_classify_second_yellow',auth.uid(),jsonb_build_object('event_id',v_id,'data',p_data));
  update public.matches set game_revision=game_revision+1 where id=m.id;
 end if;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_cards_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_items jsonb;v_players jsonb;v_history jsonb;v_manage boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Cartellini non autorizzati' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 v_manage:=app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played';
 select coalesce(jsonb_agg(jsonb_build_object('id',e.id,'kind',e.card_kind,'player_id',e.player_id,'player_name',e.scorer_name,'source',e.card_source,'reason',e.card_reason,
  'period',e.card_period,'period_minute',e.card_period_minute,'extra_minute',e.card_extra_minute,'minute',e.minute,'display_minute',e.card_minute)
  order by e.card_period,e.card_period_elapsed_seconds,e.card_sequence_no,e.id),'[]'::jsonb) into v_items
 from public.match_events e where e.match_id=m.id and e.event_type='card' and e.card_archived_at is null;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number) order by c.display_name_snapshot),'[]'::jsonb)
 into v_players from public.match_convocations c where c.match_id=m.id and c.is_active;
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select revision,action,changed_at from public.match_game_changes where match_id=m.id order by revision desc limit 5) h;
 return jsonb_build_object('revision',m.game_revision,'players',v_players,'items',v_items,'history',v_history,'can_manage',v_manage);
end $function$;

CREATE OR REPLACE FUNCTION public.match_cards_get_v2(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;b jsonb;
begin
 select * into m from public.matches where id=p_match_id for share;
 b:=public.match_cards_get(p_match_id); -- autorizzazione same-team nella030
 return b||jsonb_build_object('half_minutes',m.half_duration_minutes,'initialized',m.game_initialized_at is not null,
 'players',coalesce(m.game_roster_snapshot,'[]'::jsonb));
end $function$;

CREATE OR REPLACE FUNCTION public.match_detail(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_comp text;v_comps jsonb;
begin
 select * into m from public.matches where id=p_match_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Partita non disponibile' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select name into v_comp from public.competitions where id=m.competition_id and season_id=m.season_id and team_id=m.team_id;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'name',name) order by name),'[]'::jsonb) into v_comps from public.competitions where season_id=m.season_id and team_id=m.team_id;
 return jsonb_build_object('item',(to_jsonb(m)-'create_payload'-'create_request_id')||jsonb_build_object('competition_name',v_comp),
 'competitions',v_comps,'can_manage',app_private.roster_allowed(m.season_id,true) and not app_private.match_has_records(m.id));
end $function$;

CREATE OR REPLACE FUNCTION public.match_finalization_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
 SET "TimeZone" TO 'UTC'
AS $function$
declare v_match public.matches%rowtype;v_result public.match_result_versions%rowtype;v_final public.match_game_finalizations%rowtype;
 v_preview jsonb;v_blockers text[]:=array[]::text[];v_write boolean;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,false) then raise exception 'Consuntivo non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 v_write:=app_private.roster_allowed(v_match.season_id,true);
 select rv.* into v_result from public.match_result_versions rv where rv.id=v_match.active_result_version_id and rv.match_id=v_match.id;
 select ff.* into v_final from public.match_game_finalizations ff where ff.id=v_match.active_game_finalization_id and ff.match_id=v_match.id;
 if v_match.game_finalized_at is not null then
  if v_final.id is null then v_blockers:=array_append(v_blockers,'Finalizzazione pregressa senza versione037: revisione amministrativa necessaria.');end if;
  v_preview:=coalesce(v_final.preview_snapshot,jsonb_build_object('rows','[]'::jsonb,'warnings','[]'::jsonb));
 else
  v_preview:=public.match_presence_preview(v_match.id);
  if v_match.game_initialized_at is null then v_blockers:=array_append(v_blockers,'Avvia il consuntivo.');end if;
  if v_match.status<>'played' then v_blockers:=array_append(v_blockers,'La partita non è nello stato Giocata.');end if;
  if v_result.id is null or v_result.game_revision is distinct from v_match.game_revision then v_blockers:=array_append(v_blockers,'Conferma il risultato per la revisione attuale.');end if;
  v_blockers:=v_blockers||array(select jsonb_array_elements_text(coalesce(v_preview->'issues','[]'::jsonb)));
  if exists(select 1 from public.player_match_stats ps where ps.match_id=v_match.id) then
   v_blockers:=array_append(v_blockers,'Sono già presenti statistiche senza una finalizzazione attiva: non saranno sovrascritte automaticamente.');end if;
  if jsonb_array_length(coalesce(v_preview->'rows','[]'::jsonb))=0 then v_blockers:=array_append(v_blockers,'Nessuna riga di presenza verificabile.');end if;
 end if;
 return jsonb_build_object('game_revision',v_match.game_revision,'initialized',v_match.game_initialized_at is not null,
 'finalized',v_match.game_finalized_at is not null,'finalization_id',v_final.id,'finalized_at',v_final.finalized_at,
 'can_finalize',v_write and v_match.game_finalized_at is null and cardinality(v_blockers)=0,
 'can_reopen',v_write and v_match.game_finalized_at is not null and v_final.id is not null,
 'own_goals',v_result.own_goals,'opponent_goals',v_result.opponent_goals,'rows',coalesce(v_preview->'rows','[]'::jsonb),
 'warnings',coalesce(v_preview->'warnings','[]'::jsonb),'blockers',to_jsonb(v_blockers),
 'policy','Minuti interi inclusi recuperi, escluso intervallo. Presenza se il giocatore è entrato in campo, anche con 0 minuti registrati.');
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_duration_save(p_match_id uuid, p_expected_game_revision bigint, p_extra_time_1 integer, p_extra_time_2 integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica' using errcode='PT409';end if;
 if p_extra_time_1 is null or p_extra_time_2 is null or p_extra_time_1 not between 0 and 30 or p_extra_time_2 not between 0 and 30 then
 raise exception 'Recuperi ammessi da 0 a 30 minuti per tempo' using errcode='22023';end if;
 if m.extra_time_1=p_extra_time_1 and m.extra_time_2=p_extra_time_2 then return;end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'duration_update',auth.uid(),jsonb_build_object('previous',jsonb_build_array(m.extra_time_1,m.extra_time_2),'new',jsonb_build_array(p_extra_time_1,p_extra_time_2)));
 update public.matches set extra_time_1=p_extra_time_1,extra_time_2=p_extra_time_2,game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_finalize(p_match_id uuid, p_request_id uuid, p_expected_game_revision bigint, p_cards_complete boolean, p_substitutions_complete boolean, p_accept_warnings boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
 SET "TimeZone" TO 'UTC'
AS $function$
declare v_match public.matches%rowtype;v_existing public.match_game_finalizations%rowtype;v_result public.match_result_versions%rowtype;
 v_order public.match_timeline_order_versions%rowtype;v_review jsonb;v_preview jsonb;v_row jsonb;v_payload jsonb;
 v_final_id uuid:=gen_random_uuid();v_result_id uuid;v_order_id uuid;v_stats jsonb;v_player_id uuid;v_minutes int;v_own_count bigint;v_opponent_count bigint;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,true) then raise exception 'Finalizzazione non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 if p_request_id is null then raise exception 'ID richiesta obbligatorio' using errcode='22023';end if;
 v_payload:=jsonb_build_object('cards_complete',p_cards_complete,'substitutions_complete',p_substitutions_complete,'accept_warnings',p_accept_warnings);
 select ff.* into v_existing from public.match_game_finalizations ff where ff.request_id=p_request_id;
 if found then
  if v_existing.match_id=v_match.id and v_existing.finalized_by=auth.uid() and v_existing.review_payload=v_payload
   and v_match.active_game_finalization_id=v_existing.id and v_match.game_finalized_at is not null then return v_existing.id;end if;
  raise exception 'Richiesta già usata o finalizzazione non più attiva' using errcode='22023';
 end if;
 if v_match.game_finalized_at is not null then raise exception 'Partita già finalizzata. Ricarica' using errcode='22023';end if;
 if v_match.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica prima di finalizzare' using errcode='PT409';end if;
 if p_cards_complete is distinct from true or p_substitutions_complete is distinct from true then
 raise exception 'Conferma di aver completato cartellini e sostituzioni, anche se non presenti' using errcode='22023';end if;
 v_review:=public.match_finalization_get(v_match.id);
 if jsonb_array_length(v_review->'blockers')>0 then raise exception 'Finalizzazione bloccata: %',array_to_string(array(select jsonb_array_elements_text(v_review->'blockers')),' | ') using errcode='22023';end if;
 if jsonb_array_length(v_review->'warnings')>0 and p_accept_warnings is distinct from true then
 raise exception 'Esamina e accetta esplicitamente le avvertenze prima di finalizzare' using errcode='22023';end if;
 v_preview:=public.match_presence_preview(v_match.id);
 if jsonb_array_length(v_preview->'issues')>0 then raise exception 'Anteprima non coerente' using errcode='22023';end if;
 if jsonb_array_length(v_preview->'rows')<>jsonb_array_length(v_match.game_roster_snapshot) then raise exception 'Righe presenza diverse dai convocati fotografati' using errcode='22023';end if;
 if (select count(distinct rr->>'player_id') from jsonb_array_elements(v_preview->'rows')rr)<>jsonb_array_length(v_preview->'rows') then raise exception 'Righe presenza duplicate' using errcode='22023';end if;
 for v_row in select value from jsonb_array_elements(v_preview->'rows') loop
  v_player_id:=(v_row->>'player_id')::uuid;v_minutes:=(v_row->>'minutes')::int;
  if v_minutes is null or v_minutes<0 or v_minutes>(v_preview->>'total_minutes')::int or v_row->>'used' is null then raise exception 'Minuti o partecipazione non validi' using errcode='22023';end if;
  if not exists(select 1 from jsonb_array_elements(v_match.game_roster_snapshot)rp where rp->>'player_id'=v_player_id::text) then raise exception 'Giocatore non convocato nella fotografia' using errcode='22023';end if;
 end loop;
 select rv.* into strict v_result from public.match_result_versions rv where rv.id=v_match.active_result_version_id and rv.match_id=v_match.id and rv.game_revision=v_match.game_revision;
 select count(*) filter(where ge.team_side='own'),count(*) filter(where ge.team_side='opponent')
 into v_own_count,v_opponent_count from public.match_events ge where ge.match_id=v_match.id and ge.event_type='goal' and ge.archived_at is null;
 if v_own_count<>v_result.own_goals or v_opponent_count<>v_result.opponent_goals then raise exception 'Il punteggio confermato non coincide più con i gol attivi' using errcode='22023';end if;
 -- Conferma finale non cambia gli eventi: riallinea punteggio e ordine alla nuova revisione.
 insert into public.match_result_versions(match_id,game_revision,own_goals,opponent_goals,goal_log_complete,snapshot,confirmed_by)
 values(v_match.id,v_match.game_revision+1,v_result.own_goals,v_result.opponent_goals,true,v_result.snapshot||jsonb_build_object('carried_forward_for_finalization',v_final_id,'source_result_id',v_result.id),auth.uid()) returning id into v_result_id;
 v_order_id:=v_match.active_timeline_order_version_id;
 select tt.* into v_order from public.match_timeline_order_versions tt where tt.id=v_order_id and tt.match_id=v_match.id;
 if v_order.id is not null and v_order.game_revision=v_match.game_revision then
  insert into public.match_timeline_order_versions(match_id,game_revision,orders,saved_by) values(v_match.id,v_match.game_revision+1,v_order.orders,auth.uid()) returning id into v_order_id;
 end if;
 insert into public.match_game_finalizations(id,match_id,request_id,source_game_revision,finalized_game_revision,result_version_id,lineup_version_id,substitution_version_id,timeline_order_version_id,
 policy_version,preview_snapshot,review_payload,finalized_by)
 values(v_final_id,v_match.id,p_request_id,v_match.game_revision,v_match.game_revision+1,v_result_id,v_match.game_lineup_version_id,v_match.active_substitution_version_id,v_order_id,
 'v1_recovery_included_participated',v_preview,v_payload,auth.uid());
 for v_row in select value from jsonb_array_elements(v_preview->'rows') loop
  insert into public.player_match_stats(match_id,player_id,minutes_played,is_starter,goals,assists,yellow_cards,red_cards,rating,notes,finalization_id,participated,own_goals)
  values(v_match.id,(v_row->>'player_id')::uuid,(v_row->>'minutes')::int,(v_row->>'starter')::boolean,(v_row->>'goals')::int,(v_row->>'assists')::int,
   (v_row->>'yellow_cards')::int,(v_row->>'dismissals')::int,null,null,v_final_id,(v_row->>'used')::boolean,(v_row->>'own_goals')::int);
 end loop;
 select coalesce(jsonb_agg(to_jsonb(ps) order by ps.player_id,ps.id),'[]'::jsonb) into v_stats from public.player_match_stats ps where ps.match_id=v_match.id and ps.finalization_id=v_final_id;
 update public.match_game_finalizations ff set stats_snapshot=v_stats where ff.id=v_final_id;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(v_match.id,v_match.game_revision+1,'game_finalize',auth.uid(),jsonb_build_object('finalization_id',v_final_id,'result_version_id',v_result_id,'stats_rows',jsonb_array_length(v_stats),'policy','v1_recovery_included_participated'));
 update public.matches mm set active_game_finalization_id=v_final_id,game_finalized_at=now(),game_revision=game_revision+1,active_result_version_id=v_result_id,active_timeline_order_version_id=v_order_id where mm.id=v_match.id;
 return v_final_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_items jsonb;v_issues text[];v_manage boolean;v_own bigint;v_opp bigint;v_history jsonb;v_reset boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Tabellino non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 v_manage:=app_private.roster_allowed(m.season_id,true);
 v_issues:=case when m.game_initialized_at is null then app_private.game_init_issues(m.id) else array[]::text[] end;
 select coalesce(jsonb_agg(jsonb_build_object('id',e.id,'goal_kind',e.goal_kind,'team_side',e.team_side,'player_id',e.player_id,'related_player_id',e.related_player_id,
 'scorer_name',e.scorer_name,'assist_name',e.assist_name_snapshot,'period',e.period,'period_minute',e.period_minute,'extra_minute',e.extra_minute,'second',e.event_second,'minute',e.minute)
 order by e.period,e.period_elapsed_seconds,e.sequence_no,e.id),'[]'::jsonb),
 count(*) filter(where e.team_side='own'),count(*) filter(where e.team_side='opponent')
 into v_items,v_own,v_opp from public.match_events e where e.match_id=m.id and e.event_type='goal' and e.archived_at is null;
 v_reset:=not exists(select 1 from public.match_events where match_id=m.id)
 and not exists(select 1 from public.match_substitutions where match_id=m.id)
 and not exists(select 1 from public.player_match_stats where match_id=m.id)
 and not exists(select 1 from public.player_evaluations where match_id=m.id)
 and not exists(select 1 from public.match_team_evaluations where match_id=m.id);
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select revision,action,changed_at from public.match_game_changes where match_id=m.id order by revision desc limit 5) h;
 return jsonb_build_object('initialized',m.game_initialized_at is not null,'revision',m.game_revision,'match_version',m.updated_at,
 'can_initialize',v_manage and m.game_initialized_at is null and cardinality(v_issues)=0,
 'can_manage',v_manage and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played',
 'can_reset',v_manage and m.game_initialized_at is not null and m.game_finalized_at is null and v_reset,
 'issues',to_jsonb(v_issues),'players',coalesce(m.game_roster_snapshot,'[]'::jsonb),'items',v_items,
 'own_goals',v_own,'opponent_goals',v_opp,'half_minutes',m.half_duration_minutes,'history',v_history);
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_get_v2(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare base jsonb;v_items jsonb;
begin
 base:=public.match_game_get(p_match_id);
 select coalesce(jsonb_agg(x.item||jsonb_build_object('shot_zone',e.shot_zone,'assist_zone',e.assist_zone,'goal_note',e.goal_note,
 'has_assist',e.goal_has_assist,'zone_scheme',e.zone_scheme,
 'opponent_assist_name',case when e.team_side='opponent' and e.goal_kind='normal' then e.assist_name_snapshot else null end,
 'author_side',case when e.goal_kind='own_goal' then case when e.team_side='own' then 'opponent' else 'own' end else e.team_side end) order by x.ord),'[]'::jsonb)
 into v_items from jsonb_array_elements(base->'items') with ordinality x(item,ord)
 join public.match_events e on e.id=(x.item->>'id')::uuid and e.match_id=p_match_id and e.event_type='goal' and e.archived_at is null;
 base:=jsonb_set(base,'{items}',v_items);
 if exists(select 1 from public.match_substitution_versions where match_id=p_match_id) then base:=jsonb_set(base,'{can_reset}','false'::jsonb);end if;
 return base;
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_initialize(p_match_id uuid, p_expected_updated_at timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_roster jsonb;issues text[];
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Operazione non autorizzata' using errcode='42501';end if;
 if m.game_initialized_at is not null then return;end if;
 if m.updated_at is distinct from p_expected_updated_at then raise exception 'Partita cambiata. Ricarica' using errcode='PT409';end if;
 perform i.id from app_private.athlete_identities i where exists(select 1 from public.players pl
 join public.match_convocations c on c.player_id=pl.id where c.match_id=m.id and c.is_active and pl.athlete_identity_id=i.id)
 order by i.id for share;
 issues:=app_private.game_init_issues(m.id);
 if cardinality(issues)>0 then raise exception '%',array_to_string(issues,' ') using errcode='22023';end if;
 if not exists(select 1 from public.match_lineup_versions where id=m.active_lineup_version_id and match_id=m.id and action='save' and source_callups_revision=m.callups_revision) then
 raise exception 'Formazione e distinta non coerenti. Ricarica la preparazione' using errcode='22023';end if;
 -- 036: nuove gare con formazione completa, prima di congelare il consuntivo.
 if exists(select 1 from public.match_lineup_versions v where v.id=m.active_lineup_version_id and v.match_id=m.id
 and (jsonb_array_length(v.assignments_snapshot)<>jsonb_array_length(v.formation_snapshot->'positions')
 or jsonb_array_length(v.assignments_snapshot)=0)) then
 raise exception 'Completa tutti i titolari della formazione prima di avviare il consuntivo' using errcode='22023';end if;
 select jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number,
 'season_player_id',e.season_player_id,'registration_id',e.registration_id) order by c.shirt_number nulls last,c.display_name_snapshot)
 into v_roster from public.match_convocations c join app_private.match_eligible_players(m.id) e on e.player_id=c.player_id
 where c.match_id=m.id and c.is_active;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'initialize',auth.uid(),jsonb_build_object('roster',v_roster,'lineup_version',m.active_lineup_version_id));
 update public.matches set game_initialized_at=now(),game_roster_snapshot=v_roster,game_lineup_version_id=active_lineup_version_id,
 pre_game_status=status,status='played',game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_reopen(p_match_id uuid, p_finalization_id uuid, p_request_id uuid, p_expected_game_revision bigint, p_reason text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
 SET "TimeZone" TO 'UTC'
AS $function$
declare v_match public.matches%rowtype;v_final public.match_game_finalizations%rowtype;v_previous public.match_game_reopenings%rowtype;v_actual jsonb;v_id uuid;
begin
 select mm.* into v_match from public.matches mm where mm.id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(v_match.season_id,true) then raise exception 'Riapertura non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=v_match.season_id and ss.team_id=v_match.team_id) then raise exception 'Società incoerente';end if;
 if p_request_id is null or p_finalization_id is null then raise exception 'Richiesta o finalizzazione mancante' using errcode='22023';end if;
 if length(coalesce(trim(p_reason),'')) not between 10 and 500 then raise exception 'Motivo della riapertura: da10a500caratteri' using errcode='22023';end if;
 select rr.* into v_previous from public.match_game_reopenings rr where rr.request_id=p_request_id;
 if found then
  if v_previous.match_id=v_match.id and v_previous.finalization_id=p_finalization_id and v_previous.reopened_by=auth.uid()
   and v_previous.reason=trim(p_reason) and v_match.game_finalized_at is null and v_match.active_game_finalization_id is null then return v_previous.id;end if;
  raise exception 'Richiesta di riapertura già usata' using errcode='22023';end if;
 if v_match.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica prima di riaprire' using errcode='PT409';end if;
 if v_match.game_finalized_at is null or v_match.active_game_finalization_id is distinct from p_finalization_id then raise exception 'Finalizzazione non attiva. Ricarica' using errcode='22023';end if;
 select ff.* into strict v_final from public.match_game_finalizations ff where ff.id=p_finalization_id and ff.match_id=v_match.id;
 perform ps.id from public.player_match_stats ps where ps.match_id=v_match.id for update;
 select coalesce(jsonb_agg(to_jsonb(ps) order by ps.player_id,ps.id),'[]'::jsonb) into v_actual from public.player_match_stats ps where ps.match_id=v_match.id;
 if v_actual is distinct from v_final.stats_snapshot then raise exception 'Statistiche modificate fuori dal flusso di chiusura: riapertura amministrativa necessaria, nessuna riga rimossa' using errcode='22023';end if;
 insert into public.match_game_reopenings(match_id,finalization_id,request_id,reason,reopened_by)
 values(v_match.id,v_final.id,p_request_id,trim(p_reason),auth.uid()) returning id into v_id;
 delete from public.player_match_stats ps where ps.match_id=v_match.id and ps.finalization_id=v_final.id;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(v_match.id,v_match.game_revision+1,'game_reopen',auth.uid(),jsonb_build_object('finalization_id',v_final.id,'reopening_id',v_id,'reason',trim(p_reason)));
 update public.matches mm set game_finalized_at=null,active_game_finalization_id=null,game_revision=game_revision+1 where mm.id=v_match.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_game_reset_empty(p_match_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_revision then raise exception 'Consuntivo modificato. Ricarica' using errcode='PT409';end if;
 if exists(select 1 from public.match_result_versions where match_id=m.id)
 or exists(select 1 from public.match_timeline_order_versions where match_id=m.id)
 or exists(select 1 from public.match_substitution_versions where match_id=m.id)
 or exists(select 1 from public.match_events where match_id=m.id)
 or exists(select 1 from public.match_substitutions where match_id=m.id)
 or exists(select 1 from public.player_match_stats where match_id=m.id)
 or exists(select 1 from public.player_evaluations where match_id=m.id)
 or exists(select 1 from public.match_team_evaluations where match_id=m.id) then
 raise exception 'Esistono dati gara o versioni di sostituzioni, anche vuote: ritorno rapido non consentito' using errcode='22023';end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'reset_empty',auth.uid(),jsonb_build_object('previous_roster',m.game_roster_snapshot));
 update public.matches set status=coalesce(pre_game_status,'scheduled'),game_initialized_at=null,game_roster_snapshot=null,
 game_lineup_version_id=null,pre_game_status=null,game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_goal_archive(p_match_id uuid, p_event_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_event jsonb;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_revision then raise exception 'Tabellino modificato. Ricarica' using errcode='PT409';end if;
 update public.match_events e set archived_at=now() where e.id=p_event_id and e.match_id=m.id and e.event_type='goal' and e.archived_at is null returning to_jsonb(e)-'create_payload' into v_event;
 if v_event is null then raise exception 'Gol non disponibile' using errcode='42501';end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot) values(m.id,m.game_revision+1,'goal_archive',auth.uid(),v_event);
 update public.matches set game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_goal_save(p_match_id uuid, p_event_id uuid, p_request_id uuid, p_expected_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;e public.match_events%rowtype;v_id uuid;v_side text;v_kind text;v_period integer;v_local integer;v_extra integer;v_second integer:=0;
 v_player uuid;v_assist uuid;v_author text;v_assist_name text;v_own_author boolean;
 v_has_assist boolean;v_shot text;v_assist_zone text;v_note text;
begin
 m:=app_private.lock_match_game(p_match_id);
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Gol non valido' using errcode='22023';end if;
 if p_event_id is null then
  if p_request_id is null then raise exception 'ID richiesta obbligatorio' using errcode='22023';end if;
  select * into e from public.match_events where create_request_id=p_request_id;
  if found then
   if e.match_id<>m.id or e.created_by is distinct from auth.uid() or e.create_payload is distinct from p_data or e.archived_at is not null then raise exception 'Richiesta già usata' using errcode='22023';end if;
   return e.id;
  end if;
 else
  select * into e from public.match_events where id=p_event_id and match_id=m.id and event_type='goal' and archived_at is null for update;
  if not found then raise exception 'Gol non disponibile' using errcode='42501';end if;
  -- Secondi rimossi dall'input, ma quelli preesistenti non vengono cancellati.
  v_second:=coalesce(e.event_second,0);
 end if;
 if m.game_revision is distinct from p_expected_revision then raise exception 'Tabellino modificato. Ricarica' using errcode='PT409';end if;
 v_side:=p_data->>'team_side';v_kind:=p_data->>'goal_kind';
 if v_side is null or v_side not in ('own','opponent') or v_kind is null or v_kind not in ('normal','penalty','own_goal') then raise exception 'Squadra o tipo gol non valido' using errcode='22023';end if;
 if coalesce(p_data->>'period','')!~'^[12]$' or coalesce(p_data->>'period_minute','')!~'^[0-9]{1,2}$'
 or coalesce(p_data->>'extra_minute','')!~'^[0-9]{1,2}$' then raise exception 'Tempo/minuti non validi' using errcode='22023';end if;
 v_period:=(p_data->>'period')::integer;v_local:=(p_data->>'period_minute')::integer;v_extra:=(p_data->>'extra_minute')::integer;
 if v_local not between 0 and m.half_duration_minutes or v_extra not between 0 and 30
 or (v_extra>0 and v_local<>m.half_duration_minutes) then raise exception 'Minuto fuori intervallo; recupero solo al termine del tempo' using errcode='22023';end if;
 v_player:=nullif(p_data->>'player_id','')::uuid;v_assist:=nullif(p_data->>'related_player_id','')::uuid;
 v_has_assist:=coalesce((p_data->>'has_assist')::boolean,v_assist is not null);
 v_shot:=nullif(trim(p_data->>'shot_zone'),'');v_assist_zone:=nullif(trim(p_data->>'assist_zone'),'');v_note:=nullif(trim(p_data->>'goal_note'),'');
 if (v_shot is not null and v_shot!~'^[A-F][1-5]$') or (v_assist_zone is not null and v_assist_zone!~'^[A-F][1-5]$') then raise exception 'Zona non valida: da A1 a F5' using errcode='22023';end if;
 if length(coalesce(v_note,''))>500 then raise exception 'Note massimo 500 caratteri' using errcode='22023';end if;
 v_own_author:=(v_side='own' and v_kind<>'own_goal') or (v_side='opponent' and v_kind='own_goal');
 if v_own_author then
  select x->>'name' into v_author from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_player::text;
  if not found then raise exception 'Scegli un autore fra i convocati fotografati' using errcode='22023';end if;
 else
  if v_player is not null then raise exception 'Autore avversario: non selezionare un nostro giocatore' using errcode='22023';end if;
  if length(coalesce(p_data->>'scorer_name',''))>120 then raise exception 'Nome autore massimo 120 caratteri' using errcode='22023';end if;
  v_author:=nullif(trim(p_data->>'scorer_name'),'');
 end if;
 if v_kind<>'normal' and (v_has_assist or v_assist is not null or v_assist_zone is not null or nullif(trim(p_data->>'opponent_assist_name'),'') is not null) then
 raise exception 'Nella convenzione attuale rigori e autogol non hanno assist' using errcode='22023';end if;
 if not v_has_assist and (v_assist is not null or v_assist_zone is not null or nullif(trim(p_data->>'opponent_assist_name'),'') is not null) then
 raise exception 'Attiva Assist presente oppure rimuovi i dettagli dell’assist' using errcode='22023';end if;
 if v_has_assist then
  if v_side='own' then
   if nullif(trim(p_data->>'opponent_assist_name'),'') is not null then raise exception 'Non inserire assistente avversario per un gol nostro' using errcode='22023';end if;
   if v_assist is not null then
    if v_assist=v_player then raise exception 'Assistente e marcatore devono essere diversi' using errcode='22023';end if;
    select x->>'name' into v_assist_name from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_assist::text;
    if not found then raise exception 'Assistente non fra i convocati fotografati' using errcode='22023';end if;
   end if;
  else
   if v_assist is not null then raise exception 'Assist avversario: non usare ID di nostri giocatori' using errcode='22023';end if;
   if length(coalesce(p_data->>'opponent_assist_name',''))>120 then raise exception 'Nome assistente massimo 120 caratteri' using errcode='22023';end if;
   v_assist_name:=nullif(trim(p_data->>'opponent_assist_name'),'');
  end if;
 end if;
 if p_event_id is null then
  insert into public.match_events(match_id,player_id,related_player_id,event_type,minute,extra_minute,team_side,created_by,
   goal_kind,period,period_minute,event_second,period_elapsed_seconds,sequence_no,scorer_name,assist_name_snapshot,
   goal_has_assist,shot_zone,assist_zone,goal_note,zone_scheme,create_request_id,create_payload)
  values(m.id,v_player,v_assist,'goal',(v_period-1)*m.half_duration_minutes+v_local,v_extra,v_side,auth.uid(),v_kind,v_period,v_local,0,
   (v_local+v_extra)*60,m.game_revision+1,v_author,v_assist_name,v_has_assist,v_shot,v_assist_zone,v_note,'6x5_author_attacking_up_v1',p_request_id,p_data) returning id into v_id;
 else
  update public.match_events set player_id=v_player,related_player_id=v_assist,minute=(v_period-1)*m.half_duration_minutes+v_local,extra_minute=v_extra,
   team_side=v_side,goal_kind=v_kind,period=v_period,period_minute=v_local,event_second=v_second,period_elapsed_seconds=(v_local+v_extra)*60+v_second,
   scorer_name=v_author,assist_name_snapshot=v_assist_name,goal_has_assist=v_has_assist,shot_zone=v_shot,assist_zone=v_assist_zone,goal_note=v_note,zone_scheme='6x5_author_attacking_up_v1'
  where id=p_event_id returning id into v_id;
 end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,case when p_event_id is null then 'goal_create' else 'goal_update' end,auth.uid(),jsonb_build_object('event_id',v_id,'data',p_data,'preserved_second',v_second));
 update public.matches set game_revision=game_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_lineup_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_players jsonb;v_catalog jsonb;v_current jsonb;v_history jsonb;v_legacy boolean;v_plan public.match_tactical_plan_versions%rowtype;v_valid boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Formazione non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',coalesce(c.display_name_snapshot,'Convocato da verificare'),
 'shirt_number',c.shirt_number,'eligible',exists(select 1 from app_private.match_eligible_players(m.id) e where e.player_id=c.player_id)) order by c.display_name_snapshot,c.player_id),'[]'::jsonb)
 into v_players from public.match_convocations c where c.match_id=m.id and c.is_active;
 if m.game_initialized_at is not null then
 select coalesce(jsonb_agg(p||jsonb_build_object('eligible',true) order by p->>'name'),'[]'::jsonb) into v_players
 from jsonb_array_elements(coalesce(m.game_roster_snapshot,'[]'::jsonb))p;
 end if;
 v_catalog:=public.tactical_formations_list(m.season_id);
 select jsonb_build_object('formation',v.formation_snapshot,'assignments',v.assignments_snapshot,'bench',v.bench_snapshot) into v_current
 from public.match_lineup_versions v where v.id=m.active_lineup_version_id and v.match_id=m.id and v.action='save';
 v_legacy:=m.active_lineup_version_id is null and exists(select 1 from public.match_lineups where match_id=m.id and is_active);
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select revision,action,saved_at,formation_snapshot->>'name' formation_name from public.match_lineup_versions where match_id=m.id order by revision desc limit 5) h;
 select * into v_plan from public.match_tactical_plan_versions where id=m.active_tactical_plan_version_id and match_id=m.id;
 v_valid:=v_plan.id is not null and v_plan.lineup_version_id is not distinct from m.active_lineup_version_id;
 return jsonb_build_object('players',v_players,'formations',v_catalog->'items','current',v_current,'revision',m.lineup_revision,'callups_revision',m.callups_revision,'history',v_history,'legacy',v_legacy,
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.status in ('scheduled','postponed') and not app_private.match_has_result_records(m.id) and not v_legacy,
 'captain_id',case when v_valid then v_plan.plan->>'captain_id' else null end,
 'vice_captain_id',case when v_valid then v_plan.plan->>'vice_captain_id' else null end,
 'tactical_plan_stale',v_plan.id is not null and not v_valid);
end $function$;

CREATE OR REPLACE FUNCTION public.match_lineup_reset(p_match_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Reset non autorizzato' using errcode='42501';end if;
 if m.status not in ('scheduled','postponed') or app_private.match_has_result_records(m.id) then raise exception 'Azzera consentito solo prima dei dati gara' using errcode='22023';end if;
 if m.active_lineup_version_id is null then
  if exists(select 1 from public.match_lineups where match_id=m.id and is_active) then raise exception 'Formazione pregressa non versionata: revisione amministrativa necessaria' using errcode='22023';end if;
  return;
 end if;
 if m.lineup_revision is distinct from p_expected_revision then raise exception 'Formazione cambiata. Ricarica' using errcode='PT409';end if;
 insert into public.match_lineup_versions(match_id,revision,source_callups_revision,action,saved_by)
 values(m.id,m.lineup_revision+1,m.callups_revision,'reset',auth.uid());
 update public.match_lineups set is_active=false where match_id=m.id and is_active;
 update public.matches set active_lineup_version_id=null,formation_id=null,lineup_revision=lineup_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_lineup_save(p_match_id uuid, p_expected_revision bigint, p_expected_callups_revision bigint, p_formation_id uuid, p_formation_snapshot jsonb, p_assignments jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_catalog jsonb;v_formation jsonb;v_slot jsonb;v_entry jsonb;c public.match_convocations%rowtype;
 v_assignments jsonb:='[]'::jsonb;v_bench jsonb;v_id uuid;v_slot_id uuid;v_code text;v_player uuid;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Scrittura formazione non autorizzata' using errcode='42501';end if;
 if m.status not in ('scheduled','postponed') or app_private.match_has_result_records(m.id) then raise exception 'Formazione in sola lettura per stato o dati gara' using errcode='22023';end if;
 if m.active_lineup_version_id is null and exists(select 1 from public.match_lineups where match_id=m.id and is_active) then raise exception 'Formazione pregressa non versionata: serve verifica amministrativa' using errcode='22023';end if;
 if m.lineup_revision is distinct from p_expected_revision or m.callups_revision is distinct from p_expected_callups_revision then raise exception 'Formazione o distinta cambiate. Ricarica' using errcode='PT409';end if;
 if not exists(select 1 from public.match_convocations where match_id=m.id and is_active) then raise exception 'Salva prima almeno un convocato' using errcode='22023';end if;
 perform i.id from app_private.athlete_identities i where exists(
 select 1 from public.players pl join public.match_convocations cc on cc.player_id=pl.id
 where cc.match_id=m.id and cc.is_active and pl.athlete_identity_id=i.id) order by i.id for share;
 if exists(select 1 from public.match_convocations cc where cc.match_id=m.id and cc.is_active and not exists(
 select 1 from app_private.match_eligible_players(m.id) e where e.player_id=cc.player_id)) then
 raise exception 'Un convocato non è più compatibile alla data partita. Azzera la formazione e correggi la distinta' using errcode='22023';end if;
 perform 1 from public.formations where id=p_formation_id and (team_id=m.team_id or (team_id is null and is_system)) for share;
 if not found then raise exception 'Modulo non disponibile nella società' using errcode='42501';end if;
 v_catalog:=public.tactical_formations_list(m.season_id);
 select value into v_formation from jsonb_array_elements(v_catalog->'items') where value->>'id'=p_formation_id::text;
 if v_formation is null or v_formation is distinct from p_formation_snapshot then raise exception 'Definizione modulo cambiata. Ricarica e riseleziona il modulo' using errcode='PT409';end if;
 if jsonb_array_length(v_formation->'positions') not between 5 and 11 or
 (select count(*) from jsonb_array_elements(v_formation->'positions') x where (x->>'is_goalkeeper')::boolean)=0 then raise exception 'Modulo non valido' using errcode='22023';end if;
 if (select count(*) from jsonb_array_elements(v_formation->'positions') x where (x->>'is_goalkeeper')::boolean)<>1 then raise exception 'Il modulo richiede una sola posizione portiere' using errcode='22023';end if;
 if p_assignments is null or jsonb_typeof(p_assignments)<>'array' then raise exception 'Assegnazioni non valide' using errcode='22023';end if;
 if jsonb_array_length(p_assignments)>jsonb_array_length(v_formation->'positions') then raise exception 'Troppi titolari' using errcode='22023';end if;
 if (select count(distinct x->>'position_id') from jsonb_array_elements(p_assignments) x)<>jsonb_array_length(p_assignments)
 or (select count(distinct x->>'player_id') from jsonb_array_elements(p_assignments) x)<>jsonb_array_length(p_assignments) then raise exception 'Posizione o giocatore duplicato/mancante' using errcode='22023';end if;
 for v_entry in select value from jsonb_array_elements(p_assignments) loop
  v_slot_id:=(v_entry->>'position_id')::uuid;v_player:=(v_entry->>'player_id')::uuid;
  select value into v_slot from jsonb_array_elements(v_formation->'positions') where value->>'id'=v_slot_id::text;
  if not found then raise exception 'Posizione non del modulo scelto' using errcode='42501';end if;
  select * into c from public.match_convocations where match_id=m.id and player_id=v_player and is_active;
  if not found then raise exception 'Assegna soltanto convocati attivi' using errcode='42501';end if;
  v_assignments:=v_assignments||jsonb_build_array(jsonb_build_object('position_id',v_slot_id,'position_code',v_slot->>'code',
  'player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number));
 end loop;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',cc.player_id,'name',cc.display_name_snapshot,'shirt_number',cc.shirt_number) order by cc.shirt_number nulls last,cc.display_name_snapshot),'[]'::jsonb)
 into v_bench from public.match_convocations cc where cc.match_id=m.id and cc.is_active and not exists(select 1 from jsonb_array_elements(v_assignments) x where x->>'player_id'=cc.player_id::text);
 insert into public.match_lineup_versions(match_id,revision,source_callups_revision,action,formation_id,formation_snapshot,assignments_snapshot,bench_snapshot,saved_by)
 values(m.id,m.lineup_revision+1,m.callups_revision,'save',p_formation_id,v_formation,v_assignments,v_bench,auth.uid()) returning id into v_id;
 update public.match_lineups set is_active=false where match_id=m.id and is_active;
 for c in select * from public.match_convocations where match_id=m.id and is_active loop
  v_slot_id:=null;v_code:=null;
  select (x->>'position_id')::uuid,x->>'position_code' into v_slot_id,v_code from jsonb_array_elements(v_assignments) x where x->>'player_id'=c.player_id::text;
  insert into public.match_lineups(match_id,player_id,formation_position_id,position_code,is_starter,is_active)
  values(m.id,c.player_id,v_slot_id,v_code,v_slot_id is not null,true)
  on conflict(match_id,player_id) do update set formation_position_id=excluded.formation_position_id,position_code=excluded.position_code,is_starter=excluded.is_starter,is_active=true;
 end loop;
 update public.matches set formation_id=p_formation_id,active_lineup_version_id=v_id,lineup_revision=lineup_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_presence_preview(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
-- 036b_preview_alias: variabili e colonne distinte
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;sv public.match_substitution_versions%rowtype;
 st jsonb:='{}'::jsonb;v_player_json jsonb;v_player_state jsonb;z jsonb;out_s jsonb;in_s jsonb;timeline jsonb;rows_out jsonb:='[]'::jsonb;
 issues text[]:=array[]::text[];warnings text[]:=array[]::text[];
 initial_ids text[]:=array[]::text[];v_player_key text;out_id text;in_id text;actor text;assist text;label text;
 v_event_record record;v_period integer;v_local integer;v_extra integer;v_at integer;v_end integer;v_y integer;v_expected integer;v_subs jsonb;
 v_dismiss boolean;v_actor_own boolean;
begin
 select mm.* into m from public.matches mm where mm.id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Anteprima non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons ss where ss.id=m.season_id and ss.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 v_end:=2*m.half_duration_minutes+m.extra_time_1+m.extra_time_2;
 if m.game_initialized_at is null then
 return jsonb_build_object('initialized',false,'can_manage',false,'rows','[]'::jsonb,'issues',jsonb_build_array('Avvia prima il consuntivo.'),'warnings','[]'::jsonb,
 'game_revision',m.game_revision,'half_minutes',m.half_duration_minutes,'extra_time_1',m.extra_time_1,'extra_time_2',m.extra_time_2,'total_minutes',v_end);end if;
 select ll.* into l from public.match_lineup_versions ll where ll.id=m.game_lineup_version_id and ll.match_id=m.id and ll.action='save';
 if not found then issues:=array_append(issues,'Fotografia della formazione non disponibile.');end if;
 select vv.* into sv from public.match_substitution_versions vv where vv.id=m.active_substitution_version_id and vv.match_id=m.id and vv.action='save';
 v_subs:=coalesce(sv.substitutions,'[]'::jsonb);
 if sv.id is not null and sv.snapshot->>'lineup_version_id' is distinct from m.game_lineup_version_id::text then
 issues:=array_append(issues,'Sostituzioni riferite a una formazione diversa dalla fotografia della gara.');end if;
 for v_player_json in select value from jsonb_array_elements(coalesce(m.game_roster_snapshot,'[]'::jsonb)) loop
  v_player_key:=v_player_json->>'player_id';
  st:=st||jsonb_build_object(v_player_key,jsonb_build_object('player_id',v_player_key,'name',v_player_json->>'name','shirt_number',v_player_json->'shirt_number',
   'starter',false,'in_field',false,'used',false,'dismissed',false,'minutes',0,'start',0,'start_label','Inizio partita','intervals','[]'::jsonb,
   'goals',0,'own_goals',0,'assists',0,'yellow_cards',0,'dismissals',0));
 end loop;
 for v_player_json in select value from jsonb_array_elements(coalesce(l.assignments_snapshot,'[]'::jsonb)) loop
  v_player_key:=v_player_json->>'player_id';
  if v_player_key is null or not(st ? v_player_key) then issues:=array_append(issues,'Un titolare non è presente fra i convocati fotografati.');continue;end if;
  if v_player_key=any(initial_ids) then issues:=array_append(issues,'Titolare ripetuto nella formazione.');continue;end if;
  initial_ids:=array_append(initial_ids,v_player_key);
  st:=jsonb_set(st,array[v_player_key],(st->v_player_key)||jsonb_build_object('starter',true,'in_field',true,'used',true));
 end loop;
 v_expected:=case when jsonb_typeof(l.formation_snapshot->'positions')='array' then jsonb_array_length(l.formation_snapshot->'positions') else 0 end;
 if v_expected=0 or cardinality(initial_ids)<>v_expected then issues:=array_append(issues,'Formazione iniziale incompleta o non verificabile: prima della finalizzazione servirà correggere la fotografia.');end if;
 -- Timeline a minuti: stesso riferimento periodo/minuto/recupero dei moduli esistenti.
 select coalesce(jsonb_agg(q.payload order by q.period,q.local+q.extra,q.rank,q.seq),'[]'::jsonb) into timeline from(
 select (x->>'period')::int as period,(x->>'period_minute')::int as local,(x->>'extra_minute')::int as extra,1 as rank,n as seq,
 x||jsonb_build_object('type','sub','event_ref','s:'||coalesce(x->>'id','legacy:'||n::text)) as payload from jsonb_array_elements(v_subs) with ordinality t(x,n)
 union all
 select e.card_period,e.card_period_minute,e.card_extra_minute,0,coalesce(e.card_sequence_no,0),
 jsonb_build_object('type','card','event_ref','c:'||e.id::text,'player_id',e.player_id,'kind',e.card_kind,'period',e.card_period,'period_minute',e.card_period_minute,'extra_minute',e.card_extra_minute)
 from public.match_events e where e.match_id=m.id and e.event_type='card' and e.team_side='own' and e.card_archived_at is null
 union all
 select e.period,e.period_minute,e.extra_minute,2,coalesce(e.sequence_no,0),
 jsonb_build_object('type','goal','event_ref','g:'||e.id::text,'player_id',e.player_id,'assist_id',e.related_player_id,'kind',e.goal_kind,'team_side',e.team_side,
 'has_assist',e.goal_has_assist,'period',e.period,'period_minute',e.period_minute,'extra_minute',e.extra_minute)
 from public.match_events e where e.match_id=m.id and e.event_type='goal' and e.archived_at is null
 )q;
 -- 034_ordine_confermato
 z:=app_private.resolve_match_timeline(m.id,timeline);
 timeline:=z->'timeline';
 if jsonb_array_length(z->'issues')>0 then
  issues:=issues||array(select jsonb_array_elements_text(z->'issues'));
 end if;
 for v_event_record in select value as item from jsonb_array_elements(timeline) loop
  z:=v_event_record.item;v_period:=(z->>'period')::int;v_local:=(z->>'period_minute')::int;v_extra:=(z->>'extra_minute')::int;
  if v_period is null or v_local is null or v_extra is null or v_period not in (1,2) or v_local not between 0 and m.half_duration_minutes
  or v_extra<0 or (v_extra>0 and v_local<>m.half_duration_minutes) then issues:=array_append(issues,'Un evento ha tempo/minuto non verificabile.');continue;end if;

if v_extra > (
  case
    when v_period = 1 then m.extra_time_1
    else m.extra_time_2
  end
) then
  issues := array_append(
    issues,
    'Un evento supera il recupero registrato nel proprio tempo. Correggi recuperi o evento.'
  );

  continue;
end if;

  v_at:=(v_period-1)*(m.half_duration_minutes+m.extra_time_1)+v_local+v_extra;
  label:=v_period::text||'T · '||((v_period-1)*m.half_duration_minutes+v_local)::text||case when v_extra>0 then '+'||v_extra::text else '' end||' min';
  if v_period=2 and v_local=0 and v_extra=0 then label:='Intervallo';end if;
  if z->>'type'='sub' then
   out_id:=z->>'out_player_id';in_id:=z->>'in_player_id';
   if out_id is null or in_id is null or not(st ? out_id) or not(st ? in_id) or out_id=in_id then issues:=array_append(issues,'Cambio con giocatori non verificabili.');continue;end if;
   out_s:=st->out_id;in_s:=st->in_id;
   if not(out_s->>'in_field')::boolean or (in_s->>'used')::boolean or (in_s->>'dismissed')::boolean then
    issues:=array_append(issues,'Cambio non coerente con presenze o espulsioni: '||(out_s->>'name')||' → '||(in_s->>'name'));continue;end if;
   out_s:=out_s||jsonb_build_object('in_field',false,'minutes',(out_s->>'minutes')::int+v_at-(out_s->>'start')::int,
    'intervals',(out_s->'intervals')||jsonb_build_array(jsonb_build_object('from',out_s->>'start_label','to',label,'minutes',v_at-(out_s->>'start')::int,'reason','Cambio')));
   in_s:=in_s||jsonb_build_object('in_field',true,'used',true,'start',v_at,'start_label',label);
   st:=jsonb_set(jsonb_set(st,array[out_id],out_s),array[in_id],in_s);
  elsif z->>'type'='card' then
   v_player_key:=z->>'player_id';
   if v_player_key is null or not(st ? v_player_key) then issues:=array_append(issues,'Cartellino non attribuibile a un convocato fotografato.');continue;end if;
   v_player_state:=st->v_player_key;v_dismiss:=false;
   -- 033_disciplina_esplicita
   if (v_player_state->>'dismissed')::boolean then
    issues:=array_append(issues,'Cartellino successivo a una espulsione già registrata per '||(v_player_state->>'name')||': verifica eventuali duplicati.');continue;
   end if;
   if z->>'kind' in ('yellow','second_yellow') then
    v_y:=(v_player_state->>'yellow_cards')::int+1;v_player_state:=v_player_state||jsonb_build_object('yellow_cards',v_y);
    if z->>'kind'='second_yellow' then
     if v_y<>2 then issues:=array_append(issues,'Seconda ammonizione senza esattamente un primo giallo per '||(v_player_state->>'name'));
     else v_dismiss:=true;end if;
    elsif v_y>=2 then issues:=array_append(issues,'Due ammonizioni semplici per '||(v_player_state->>'name')||': classifica la seconda come Seconda ammonizione.');end if;
   elsif z->>'kind'='red' then v_dismiss:=true;
   else issues:=array_append(issues,'Tipo cartellino non riconosciuto.');end if;
   if v_dismiss then
    if (v_player_state->>'dismissed')::boolean then warnings:=array_append(warnings,'Espulsione ripetuta per '||(v_player_state->>'name')||': non conteggiata due volte.');
    else
     if (v_player_state->>'in_field')::boolean then
      v_player_state:=v_player_state||jsonb_build_object('minutes',(v_player_state->>'minutes')::int+v_at-(v_player_state->>'start')::int,
       'intervals',(v_player_state->'intervals')||jsonb_build_array(jsonb_build_object('from',v_player_state->>'start_label','to',label,'minutes',v_at-(v_player_state->>'start')::int,'reason','Espulsione')));
     end if;
     v_player_state:=v_player_state||jsonb_build_object('in_field',false,'dismissed',true,'dismissals',1);
    end if;
   end if;
   st:=jsonb_set(st,array[v_player_key],v_player_state);
  else
   v_actor_own:=(z->>'team_side'='own' and z->>'kind'<>'own_goal') or (z->>'team_side'='opponent' and z->>'kind'='own_goal');
   if v_actor_own then
    actor:=z->>'player_id';
    if actor is null or not(st ? actor) then issues:=array_append(issues,'Gol/autogol di un nostro giocatore senza autore verificabile.');
    else
     v_player_state:=st->actor;
     if not(v_player_state->>'in_field')::boolean then issues:=array_append(issues,'Gol/autogol registrato mentre '||(v_player_state->>'name')||' non risulta in campo.');
     else
      if z->>'kind'='own_goal' then v_player_state:=v_player_state||jsonb_build_object('own_goals',(v_player_state->>'own_goals')::int+1);
      else v_player_state:=v_player_state||jsonb_build_object('goals',(v_player_state->>'goals')::int+1);end if;
      st:=jsonb_set(st,array[actor],v_player_state);
     end if;
    end if;
   end if;
   if z->>'team_side'='own' and z->>'kind'='normal' and (z->>'has_assist')::boolean then
    assist:=z->>'assist_id';
    if assist is null then warnings:=array_append(warnings,'Assist nostro presente ma non attribuito: non viene assegnato a un giocatore.');
    elsif not(st ? assist) then issues:=array_append(issues,'Assistente non verificabile.');
    elsif not(st->assist->>'in_field')::boolean then issues:=array_append(issues,'Assist registrato mentre '||(st->assist->>'name')||' non risulta in campo.');
    elsif assist=z->>'player_id' then issues:=array_append(issues,'Autore e assistente coincidono.');
    else st:=jsonb_set(st,array[assist],(st->assist)||jsonb_build_object('assists',(st->assist->>'assists')::int+1));end if;
   end if;
  end if;
 end loop;
 for v_player_key,v_player_state in select key,value from jsonb_each(st) order by value->>'name',key loop
  if (v_player_state->>'in_field')::boolean then
   v_player_state:=v_player_state||jsonb_build_object('minutes',(v_player_state->>'minutes')::int+v_end-(v_player_state->>'start')::int,
    'intervals',(v_player_state->'intervals')||jsonb_build_array(jsonb_build_object('from',v_player_state->>'start_label','to','Fine partita','minutes',v_end-(v_player_state->>'start')::int,'reason','Fine partita')));
  end if;
  -- Nessun numero apparentemente definitivo se la timeline presenta anomalie.
  if cardinality(issues)>0 then v_player_state:=v_player_state||jsonb_build_object('minutes',null);end if;
  rows_out:=rows_out||jsonb_build_array(v_player_state-'start'-'start_label'-'in_field');
 end loop;
 select coalesce(array_agg(distinct t),array[]::text[]) into issues from unnest(issues)t;
 select coalesce(array_agg(distinct t),array[]::text[]) into warnings from unnest(warnings)t;
 return jsonb_build_object('initialized',true,'can_manage',app_private.roster_allowed(m.season_id,true) and m.game_finalized_at is null and m.status='played',
 'game_revision',m.game_revision,'half_minutes',m.half_duration_minutes,'extra_time_1',m.extra_time_1,'extra_time_2',m.extra_time_2,
 'total_minutes',v_end,'rows',rows_out,'issues',to_jsonb(issues),'warnings',to_jsonb(warnings),'is_final',false,'minutes_include_recovery',true);
end $function$;

CREATE OR REPLACE FUNCTION public.match_result_confirm(p_match_id uuid, p_expected_game_revision bigint, p_own_goals integer, p_opponent_goals integer, p_goal_log_complete boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;own_n bigint;opp_n bigint;p jsonb;goals jsonb;v_id uuid;ord public.match_timeline_order_versions%rowtype;v_order_id uuid;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica e verifica il risultato' using errcode='PT409';end if;
 if p_goal_log_complete is distinct from true then raise exception 'Devi confermare che tutti i gol sono stati registrati, anche in caso di 0–0' using errcode='22023';end if;
 if p_own_goals is null or p_opponent_goals is null or p_own_goals not between 0 and 99 or p_opponent_goals not between 0 and 99 then
 raise exception 'Inserisci entrambi i punteggi, da 0 a 99' using errcode='22023';end if;
 if exists(select 1 from public.match_events where match_id=m.id and event_type='goal' and archived_at is null
  and (goal_kind is null or goal_kind not in ('normal','penalty','own_goal') or team_side not in ('own','opponent') or team_side is null)) then
 raise exception 'Gol pregressi con classificazione non verificabile: correggerli prima della conferma' using errcode='22023';end if;
 select count(*) filter(where team_side='own'),count(*) filter(where team_side='opponent'),
 coalesce(jsonb_agg(jsonb_build_object('event_id',id,'beneficiary',team_side,'kind',goal_kind) order by id),'[]'::jsonb)
 into own_n,opp_n,goals from public.match_events where match_id=m.id and event_type='goal' and archived_at is null;
 if own_n<>p_own_goals or opp_n<>p_opponent_goals then
 raise exception 'Punteggio non coerente: gol registrati %–%, punteggio inserito %–%. Correggi il tabellino o il risultato',own_n,opp_n,p_own_goals,p_opponent_goals using errcode='22023';end if;
 p:=public.match_presence_preview(m.id);
 -- Confermare SOLO il punteggio non cambia l'ordine degli eventi: replica la versione valida sulla nuova revisione.
 select * into ord from public.match_timeline_order_versions where id=m.active_timeline_order_version_id and match_id=m.id;
 v_order_id:=m.active_timeline_order_version_id;
 if ord.id is not null and ord.game_revision=m.game_revision then
  insert into public.match_timeline_order_versions(match_id,game_revision,orders,saved_by)
  values(m.id,m.game_revision+1,ord.orders,auth.uid()) returning id into v_order_id;
 end if;
 insert into public.match_result_versions(match_id,game_revision,own_goals,opponent_goals,goal_log_complete,snapshot,confirmed_by)
 values(m.id,m.game_revision+1,p_own_goals,p_opponent_goals,true,
 jsonb_build_object('goals',goals,'presence_issues_at_confirmation',p->'issues','presence_warnings_at_confirmation',p->'warnings','scope','score_only'),auth.uid()) returning id into v_id;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'score_confirm',auth.uid(),jsonb_build_object('result_version_id',v_id,'own_goals',p_own_goals,'opponent_goals',p_opponent_goals,
 'goal_log_complete',true,'timeline_order_version_id',v_order_id,'scope','score_only'));
 update public.matches set active_result_version_id=v_id,active_timeline_order_version_id=v_order_id,game_revision=game_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_result_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v public.match_result_versions%rowtype;p jsonb;own_n bigint;opp_n bigint;valid boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Risultato non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons where id=m.season_id and team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select * into v from public.match_result_versions where id=m.active_result_version_id and match_id=m.id;
 select count(*) filter(where team_side='own'),count(*) filter(where team_side='opponent') into own_n,opp_n
 from public.match_events where match_id=m.id and event_type='goal' and archived_at is null;
 valid:=v.id is not null and v.game_revision=m.game_revision;
 p:=public.match_presence_preview(m.id);
 return jsonb_build_object('initialized',m.game_initialized_at is not null,'game_revision',m.game_revision,
 'own_goals_registered',own_n,'opponent_goals_registered',opp_n,
 'last_own_goals',v.own_goals,'last_opponent_goals',v.opponent_goals,'confirmed',valid,'stale',v.id is not null and not valid,
 'confirmed_at',v.confirmed_at,'issues',p->'issues','warnings',p->'warnings',
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played',
 'statistics_finalized',m.game_finalized_at is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.match_save(p_season_id uuid, p_match_id uuid, p_request_id uuid, p_expected_updated_at timestamp with time zone, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.seasons%rowtype;m public.matches%rowtype;v_id uuid;v_comp uuid;v_date date;v_time time;v_home boolean;
 v_half integer;v_e1 integer;v_e2 integer;v_status text;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Scrittura non autorizzata' using errcode='42501';end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Dati partita non validi' using errcode='22023';end if;
 select * into strict s from public.seasons where id=p_season_id;
 if nullif(trim(p_data->>'opponent_name'),'') is null or length(p_data->>'opponent_name')>120 then raise exception 'Avversario obbligatorio, massimo 120 caratteri' using errcode='22023';end if;
 if length(coalesce(p_data->>'location',''))>250 or length(coalesce(p_data->>'notes',''))>5000 then raise exception 'Luogo massimo 250, note massimo 5000 caratteri' using errcode='22023';end if;
 v_date:=nullif(p_data->>'match_date','')::date;v_time:=nullif(p_data->>'kickoff_time','')::time;
 v_comp:=nullif(p_data->>'competition_id','')::uuid;v_home:=(p_data->>'is_home')::boolean;v_status:=p_data->>'status';
 if v_date is null or v_time is null or v_home is null or v_time=time '24:00' then raise exception 'Data, ora e casa/trasferta obbligatori' using errcode='22023';end if;
 if (s.start_date is not null and v_date<s.start_date) or (s.end_date is not null and v_date>s.end_date) then raise exception 'Data fuori dalla stagione' using errcode='22023';end if;
 if v_status is null or v_status not in ('scheduled','played','postponed','cancelled') then raise exception 'Stato non valido' using errcode='22023';end if;
 if coalesce(p_data->>'half_duration_minutes','')!~'^[0-9]{1,2}$' or coalesce(p_data->>'extra_time_1','')!~'^[0-9]{1,2}$' or coalesce(p_data->>'extra_time_2','')!~'^[0-9]{1,2}$' then raise exception 'Durate non valide' using errcode='22023';end if;
 v_half:=(p_data->>'half_duration_minutes')::integer;v_e1:=(p_data->>'extra_time_1')::integer;v_e2:=(p_data->>'extra_time_2')::integer;
 if v_half not between 1 and 90 or v_e1 not between 0 and 30 or v_e2 not between 0 and 30 then raise exception 'Tempo da 1 a 90 minuti; recuperi da 0 a 30' using errcode='22023';end if;
 if v_status='played' and v_date+v_time+make_interval(mins=>2*v_half+v_e1+v_e2)>now() at time zone 'Europe/Rome' then raise exception 'Non segnare Giocata una partita con fine teorica futura' using errcode='22023';end if;
 if v_comp is not null then
  perform 1 from public.competitions where id=v_comp and season_id=s.id and team_id=s.team_id for share;
  if not found then raise exception 'Competizione non della stagione selezionata' using errcode='42501';end if;
 end if;
 if p_match_id is null then
  if p_request_id is null then raise exception 'Identificativo richiesta obbligatorio';end if;
  perform pg_advisory_xact_lock(hashtextextended(p_request_id::text,0));
  select * into m from public.matches where create_request_id=p_request_id;
  if found then
   if m.created_by is distinct from auth.uid() or m.season_id<>p_season_id or m.create_payload is distinct from p_data then raise exception 'Richiesta già utilizzata con dati diversi' using errcode='22023';end if;
   return m.id;
  end if;
  insert into public.matches(team_id,season_id,competition_id,match_date,kickoff_time,opponent_name,is_home,location,half_duration_minutes,extra_time_1,extra_time_2,status,notes,created_by,create_request_id,create_payload)
  values(s.team_id,s.id,v_comp,v_date,v_time,trim(p_data->>'opponent_name'),v_home,nullif(trim(p_data->>'location'),''),v_half,v_e1,v_e2,v_status,nullif(trim(p_data->>'notes'),''),auth.uid(),p_request_id,p_data) returning id into v_id;
 else
  select * into m from public.matches where id=p_match_id for update;
  if not found or m.season_id<>s.id or m.team_id<>s.team_id then raise exception 'Partita non disponibile' using errcode='42501';end if;
  if m.updated_at is distinct from p_expected_updated_at then raise exception 'Partita modificata da un altro operatore. Riapri il dettaglio' using errcode='PT409';end if;
  if app_private.match_has_records(m.id) then raise exception 'Partita con distinta, eventi o statistiche: modifica anagrafica da gestire nel modulo successivo' using errcode='22023';end if;
  update public.matches set competition_id=v_comp,match_date=v_date,kickoff_time=v_time,opponent_name=trim(p_data->>'opponent_name'),is_home=v_home,
  location=nullif(trim(p_data->>'location'),''),half_duration_minutes=v_half,extra_time_1=v_e1,extra_time_2=v_e2,status=v_status,notes=nullif(trim(p_data->>'notes'),'') where id=m.id returning id into v_id;
 end if;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_starting_lineup_correct(p_match_id uuid, p_expected_game_revision bigint, p_expected_lineup_version uuid, p_assignments jsonb, p_reason text, p_clear_tactical_plan boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
-- 036b_lineup_alias: variabili JSON e alias SQL distinti
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;tp public.match_tactical_plan_versions%rowtype;sv public.match_substitution_versions%rowtype;
 v_assignment_json jsonb;v_roster_person jsonb;slot jsonb;players jsonb;assignments jsonb:='[]'::jsonb;bench jsonb;v_id uuid;v_plan_id uuid;v_sub_id uuid;
 v_position uuid;v_player uuid;v_compatible boolean:=true;v_key text;v_value jsonb;v_plan_revision bigint;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_game_revision or m.game_lineup_version_id is distinct from p_expected_lineup_version then raise exception 'Consuntivo o fotografia cambiati. Ricarica' using errcode='PT409';end if;
 if length(coalesce(trim(p_reason),'')) not between 10 and 500 then raise exception 'Indica un motivo da 10 a 500 caratteri' using errcode='22023';end if;
 if p_clear_tactical_plan is null then raise exception 'Scelta sul piano tattico mancante' using errcode='22023';end if;
 select * into l from public.match_lineup_versions where id=m.game_lineup_version_id and match_id=m.id and action='save';
 if not found then raise exception 'Fotografia iniziale non disponibile: revisione amministrativa necessaria' using errcode='22023';end if;
 if jsonb_typeof(p_assignments)<>'array' or p_assignments is null then raise exception 'Assegnazioni non valide' using errcode='22023';end if;
 if jsonb_array_length(p_assignments)<>jsonb_array_length(l.formation_snapshot->'positions') or jsonb_array_length(p_assignments)=0 then raise exception 'Compila tutte le posizioni del modulo fotografato' using errcode='22023';end if;
 if (select count(distinct x->>'position_id') from jsonb_array_elements(p_assignments)x)<>jsonb_array_length(p_assignments)
 or (select count(distinct x->>'player_id') from jsonb_array_elements(p_assignments)x)<>jsonb_array_length(p_assignments) then raise exception 'Posizioni/giocatori duplicati o mancanti' using errcode='22023';end if;
 players:=m.game_roster_snapshot;
 for v_assignment_json in select value from jsonb_array_elements(p_assignments) loop
  v_position:=(v_assignment_json->>'position_id')::uuid;v_player:=(v_assignment_json->>'player_id')::uuid;
  select value into slot from jsonb_array_elements(l.formation_snapshot->'positions') where value->>'id'=v_position::text;
  if not found then raise exception 'Posizione non appartenente al modulo fotografato' using errcode='22023';end if;
  select value into v_roster_person from jsonb_array_elements(players) where value->>'player_id'=v_player::text;
  if not found then raise exception 'Usa soltanto convocati fotografati all’avvio del consuntivo' using errcode='22023';end if;
  assignments:=assignments||jsonb_build_array(jsonb_build_object('position_id',v_position,'position_code',slot->>'code','player_id',v_player,'name',v_roster_person->>'name','shirt_number',v_roster_person->'shirt_number'));
 end loop;
 select coalesce(jsonb_agg(bench_player.value order by bench_player.value->>'name'),'[]'::jsonb)
 into bench from jsonb_array_elements(players) as bench_player(value)
 where not exists(
  select 1 from jsonb_array_elements(assignments) as bench_assignment(value)
  where bench_assignment.value->>'player_id'=bench_player.value->>'player_id'
 );
 select * into tp from public.match_tactical_plan_versions where id=m.active_tactical_plan_version_id and match_id=m.id;
 if tp.id is not null and not p_clear_tactical_plan then
  if nullif(tp.plan->>'captain_id','') is not null and not exists(select 1 from jsonb_array_elements(assignments) as assignment_row(value) where assignment_row.value->>'player_id'=tp.plan->>'captain_id') then v_compatible:=false;end if;
  for v_key,v_value in select key,value from jsonb_each(tp.plan) loop
   if jsonb_typeof(v_value)='array' and exists(select 1 from jsonb_array_elements_text(v_value)t where not exists(select 1 from jsonb_array_elements(assignments) as assignment_row(value) where assignment_row.value->>'player_id'=t.value)) then v_compatible:=false;end if;
  end loop;
  if not v_compatible then raise exception 'Capitano/piazzati assegnati a giocatori non più titolari. Se vuoi proseguire, autorizza l’azzeramento del piano e poi ricompilalo nel pannello piazzati' using errcode='22023';end if;
 end if;
 insert into public.match_lineup_versions(match_id,revision,source_callups_revision,action,formation_id,formation_snapshot,assignments_snapshot,bench_snapshot,saved_by)
 values(m.id,m.lineup_revision+1,m.callups_revision,'save',l.formation_id,l.formation_snapshot,assignments,bench,auth.uid()) returning id into v_id;
 -- Mantiene coerente la tabella corrente, senza creare statistiche/presenze definitive.
 update public.match_lineups set is_active=false where match_id=m.id and is_active;
 for v_roster_person in select value from jsonb_array_elements(players) loop
  v_position:=null;slot:=null;
  select value into slot from jsonb_array_elements(assignments) as assignment_row(value) where assignment_row.value->>'player_id'=v_roster_person->>'player_id';
  v_position:=(slot->>'position_id')::uuid;
  insert into public.match_lineups(match_id,player_id,formation_position_id,position_code,is_starter,is_active)
  values(m.id,(v_roster_person->>'player_id')::uuid,v_position,slot->>'position_code',v_position is not null,true)
  on conflict(match_id,player_id) do update set formation_position_id=excluded.formation_position_id,position_code=excluded.position_code,is_starter=excluded.is_starter,is_active=true;
 end loop;
 v_plan_id:=m.active_tactical_plan_version_id;v_plan_revision:=m.tactical_plan_revision;
 if tp.id is not null then
  v_plan_revision:=v_plan_revision+1;
  if p_clear_tactical_plan then
   insert into public.match_tactical_plan_versions(match_id,revision,action,plan,snapshot,saved_by)
   values(m.id,v_plan_revision,'reset','{}'::jsonb,jsonb_build_object('previous_plan_id',tp.id,'reason',trim(p_reason)),auth.uid());v_plan_id:=null;
  else
   insert into public.match_tactical_plan_versions(match_id,revision,lineup_version_id,action,plan,snapshot,saved_by)
   values(m.id,v_plan_revision,v_id,'save',tp.plan,tp.snapshot,auth.uid()) returning id into v_plan_id;
  end if;
 end if;
 select * into sv from public.match_substitution_versions where id=m.active_substitution_version_id and match_id=m.id and action='save';
 v_sub_id:=m.active_substitution_version_id;
 if sv.id is not null then
  insert into public.match_substitution_versions(match_id,revision,action,substitutions,snapshot,saved_by)
  values(m.id,m.substitutions_revision+1,'save',sv.substitutions,sv.snapshot||jsonb_build_object('lineup_version_id',v_id,'game_revision',m.game_revision+1),auth.uid()) returning id into v_sub_id;
 end if;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'starting_lineup_correct',auth.uid(),jsonb_build_object('reason',trim(p_reason),'previous_lineup_version',l.id,'new_lineup_version',v_id,
 'previous_tactical_plan_version',tp.id,'new_tactical_plan_version',v_plan_id,'previous_substitution_version',sv.id,'new_substitution_version',v_sub_id,'assignments',assignments));
 update public.matches set lineup_revision=lineup_revision+1,active_lineup_version_id=v_id,game_lineup_version_id=v_id,formation_id=l.formation_id,
 active_tactical_plan_version_id=v_plan_id,tactical_plan_revision=v_plan_revision,
 game_tactical_plan_snapshot=case when v_plan_id is null then null else jsonb_build_object('version_id',v_plan_id,'plan',tp.plan,'snapshot',tp.snapshot) end,
 active_substitution_version_id=v_sub_id,substitutions_revision=substitutions_revision+case when sv.id is not null then 1 else 0 end,
 game_revision=game_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_starting_lineup_correction_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Correzione formazione non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons where id=m.season_id and team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select * into l from public.match_lineup_versions where id=m.game_lineup_version_id and match_id=m.id and action='save';
 return jsonb_build_object('initialized',m.game_initialized_at is not null,'game_revision',m.game_revision,'lineup_version_id',l.id,
 'formation',l.formation_snapshot,'assignments',coalesce(l.assignments_snapshot,'[]'::jsonb),'players',coalesce(m.game_roster_snapshot,'[]'::jsonb),
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played' and l.id is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.match_substitutions_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v public.match_substitution_versions%rowtype;v_items jsonb;v_players jsonb;v_history jsonb;v_manage boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Sostituzioni non autorizzate' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 v_manage:=app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played';
 select * into v from public.match_substitution_versions where id=m.active_substitution_version_id and match_id=m.id;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number) order by c.display_name_snapshot),'[]'::jsonb)
 into v_players from public.match_convocations c where c.match_id=m.id and c.is_active;
 select coalesce(jsonb_agg(jsonb_build_object('id',x->>'id','out_player_id',x->>'out_player_id','in_player_id',x->>'in_player_id','out_name',x->>'out_name','in_name',x->>'in_name',
  'period',x->>'period','period_minute',(x->>'period_minute')::int,'extra_minute',(x->>'extra_minute')::int,'minute',(x->>'minute')::int,'note',x->>'note')
  order by (x->>'period')::int,(x->>'period_minute')::int,(x->>'extra_minute')::int,x->>'id'),'[]'::jsonb) into v_items
 from jsonb_array_elements(coalesce(v.substitutions,'[]'::jsonb)) x;
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select revision,action,saved_at from public.match_substitution_versions where match_id=m.id order by revision desc limit 5) h;
 return jsonb_build_object('revision',m.substitutions_revision,'players',v_players,'items',v_items,'history',v_history,'can_manage',v_manage,
 'has_saved',v.id is not null,'stale',v.id is not null and v.snapshot->>'lineup_version_id' is distinct from m.active_lineup_version_id::text);
end $function$;

CREATE OR REPLACE FUNCTION public.match_substitutions_get_v2(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;v public.match_substitution_versions%rowtype;h jsonb;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Sostituzioni non autorizzate' using errcode='42501';end if;
 if not exists(select 1 from public.seasons where id=m.season_id and team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select * into l from public.match_lineup_versions where id=m.game_lineup_version_id and match_id=m.id and action='save';
 select * into v from public.match_substitution_versions where id=m.active_substitution_version_id and match_id=m.id and action='save';
 select coalesce(jsonb_agg(to_jsonb(t) order by revision desc),'[]'::jsonb) into h from(
 select revision,action,saved_at from public.match_substitution_versions where match_id=m.id order by revision desc limit 5)t;
 return jsonb_build_object('revision',m.substitutions_revision,'game_revision',m.game_revision,
 'half_minutes',m.half_duration_minutes,'initialized',m.game_initialized_at is not null,
 'players',coalesce(m.game_roster_snapshot,'[]'::jsonb),'starters',coalesce(l.assignments_snapshot,'[]'::jsonb),
 'items',coalesce(v.substitutions,'[]'::jsonb),'history',h,
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null
 and m.game_finalized_at is null and m.status='played' and l.id is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.match_substitutions_reset(p_match_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Reset non autorizzato' using errcode='42501';end if;
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Consuntivo non modificabile' using errcode='22023';end if;
 if m.active_substitution_version_id is null then return;end if;
 if m.substitutions_revision is distinct from p_expected_revision then raise exception 'Sostituzioni modificate. Ricarica' using errcode='PT409';end if;
 insert into public.match_substitution_versions(match_id,revision,action,substitutions,snapshot,saved_by)
 values(m.id,m.substitutions_revision+1,'reset','[]'::jsonb,jsonb_build_object('previous_version_id',m.active_substitution_version_id),auth.uid());
 update public.matches set active_substitution_version_id=null,substitutions_revision=substitutions_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_substitutions_save(p_match_id uuid, p_expected_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v_id uuid;v_items jsonb;v_out uuid;v_in uuid;v_period integer;v_local integer;v_extra integer;v_seen uuid[]:=array[]::uuid[];v_seen_out uuid[]:=array[]::uuid[];i int;v_item jsonb;v_name text;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Scrittura sostituzioni non autorizzata' using errcode='42501';end if;
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Consuntivo non modificabile' using errcode='22023';end if;
 if m.substitutions_revision is distinct from p_expected_revision then raise exception 'Sostituzioni modificate. Ricarica' using errcode='PT409';end if;
 if p_data is null or jsonb_typeof(p_data)<>'array' then raise exception 'Sostituzioni non valide' using errcode='22023';end if;
 v_items:='[]'::jsonb;
 for i in 1..jsonb_array_length(p_data) loop
  v_item:=p_data->i-1;
  if v_item is null or jsonb_typeof(v_item)<>'object' then raise exception 'Sostituzione non valida' using errcode='22023';end if;
  v_out:=nullif(v_item->>'out_player_id','')::uuid;v_in:=nullif(v_item->>'in_player_id','')::uuid;
  if v_out is null or v_in is null then raise exception 'Seleziona uscente ed entrante' using errcode='22023';end if;
  if v_out=v_in then raise exception 'Entrante e uscente devono essere diversi' using errcode='22023';end if;
  if v_out=any(v_seen_out) then raise exception 'Un giocatore non può uscire due volte in questo modulo' using errcode='22023';end if;
  if v_in=any(v_seen) then raise exception 'Entrante già usato in un’altra sostituzione' using errcode='22023';end if;
  if not exists(select 1 from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_out::text) then raise exception 'Uscente non fra i convocati fotografati' using errcode='22023';end if;
  if not exists(select 1 from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_in::text) then raise exception 'Entrante non fra i convocati fotografati' using errcode='22023';end if;
  if coalesce(v_item->>'period','')!~'^[12]$' or coalesce(v_item->>'period_minute','')!~'^[0-9]{1,2}$' or coalesce(v_item->>'extra_minute','')!~'^[0-9]{1,2}$' then raise exception 'Tempo/minuti non validi' using errcode='22023';end if;
  v_period:=(v_item->>'period')::integer;v_local:=(v_item->>'period_minute')::integer;v_extra:=(v_item->>'extra_minute')::integer;
  if v_local not between 0 and m.half_duration_minutes or v_extra not between 0 and 30 or (v_extra>0 and v_local<>m.half_duration_minutes) then raise exception 'Minuto fuori intervallo' using errcode='22023';end if;
  if length(coalesce(v_item->>'note',''))>500 then raise exception 'Nota massimo 500 caratteri' using errcode='22023';end if;
  v_seen:=v_seen||v_in;v_seen_out:=v_seen_out||v_out;
  select x->>'name' into v_name from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_out::text;
  v_items:=v_items||jsonb_build_object('out_player_id',v_out,'in_player_id',v_in,'out_name',v_name,'in_name',
   (select x->>'name' from jsonb_array_elements(m.game_roster_snapshot) x where x->>'player_id'=v_in::text),
   'period',v_period,'period_minute',v_local,'extra_minute',v_extra,'minute',(v_period-1)*m.half_duration_minutes+v_local,'note',nullif(trim(v_item->>'note'),''));
 end loop;
 insert into public.match_substitution_versions(match_id,revision,action,substitutions,snapshot,saved_by)
 values(m.id,m.substitutions_revision+1,'save',v_items,jsonb_build_object('lineup_version_id',m.active_lineup_version_id,'roster',m.game_roster_snapshot),auth.uid()) returning id into v_id;
 update public.matches set substitutions_revision=substitutions_revision+1,active_substitution_version_id=v_id where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_substitutions_save_v2(p_match_id uuid, p_expected_revision bigint, p_expected_game_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;r record;x jsonb;
 v_items jsonb:='[]'::jsonb;v_initial uuid[];v_field uuid[];v_used uuid[];v_ids uuid[]:=array[]::uuid[];
 v_out uuid;v_in uuid;v_event_id uuid;v_version uuid;v_period integer;v_local integer;v_extra integer;v_out_name text;v_in_name text;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.substitutions_revision is distinct from p_expected_revision or m.game_revision is distinct from p_expected_game_revision then
 raise exception 'Consuntivo cambiato. Ricarica prima di riprovare' using errcode='PT409';end if;
 select * into l from public.match_lineup_versions where id=m.game_lineup_version_id and match_id=m.id and action='save';
 if not found then raise exception 'Fotografia formazione non disponibile' using errcode='22023';end if;
 if p_data is null or jsonb_typeof(p_data)<>'array' then raise exception 'Lista sostituzioni non valida' using errcode='22023';end if;
 if jsonb_array_length(p_data)>100 then raise exception 'Troppi cambi per questa modalità senza rientri' using errcode='22023';end if;
 select coalesce(array_agg((t->>'player_id')::uuid),array[]::uuid[]) into v_initial from jsonb_array_elements(l.assignments_snapshot)t;
 if cardinality(v_initial)<>(select count(distinct a) from unnest(v_initial)a) then raise exception 'Titolari duplicati nella fotografia formazione' using errcode='22023';end if;
 v_field:=v_initial;v_used:=v_initial;
 -- Valida i tipi prima dell'ordinamento/cast.
 for x in select value from jsonb_array_elements(p_data) loop
  if jsonb_typeof(x)<>'object' or coalesce(x->>'period','')!~'^[12]$' or coalesce(x->>'period_minute','')!~'^[0-9]{1,2}$'
   or coalesce(x->>'extra_minute','')!~'^[0-9]{1,2}$' then raise exception 'Tempo/minuti del cambio non validi' using errcode='22023';end if;
 end loop;
 -- 036: solo controlli strutturali. La sequenza effettiva è verificata dall’anteprima con ordine034.
 for r in select value as item,ordinality as position from jsonb_array_elements(p_data) with ordinality
 order by (value->>'period')::integer,((value->>'period_minute')::integer+(value->>'extra_minute')::integer),ordinality loop
  x:=r.item;
  v_out:=nullif(x->>'out_player_id','')::uuid;v_in:=nullif(x->>'in_player_id','')::uuid;
  v_event_id:=coalesce(nullif(x->>'id','')::uuid,gen_random_uuid());
  if v_event_id=any(v_ids) then raise exception 'ID cambio duplicato' using errcode='22023';end if;
  v_ids:=array_append(v_ids,v_event_id);
  v_period:=(x->>'period')::integer;v_local:=(x->>'period_minute')::integer;v_extra:=(x->>'extra_minute')::integer;
  if v_local not between 0 and m.half_duration_minutes or v_extra not between 0 and 30 or (v_extra>0 and v_local<>m.half_duration_minutes) then
  raise exception 'Minuto fuori intervallo. Il recupero si indica al termine del tempo' using errcode='22023';end if;
  if v_out is null or v_in is null or v_out=v_in then raise exception 'Scegli uscente ed entrante diversi' using errcode='22023';end if;
  select t->>'name' into v_out_name from jsonb_array_elements(m.game_roster_snapshot)t where t->>'player_id'=v_out::text;
  if not found then raise exception 'Uscente non fra i convocati fotografati' using errcode='22023';end if;
  select t->>'name' into v_in_name from jsonb_array_elements(m.game_roster_snapshot)t where t->>'player_id'=v_in::text;
  if not found then raise exception 'Entrante non fra i convocati fotografati' using errcode='22023';end if;
  if length(coalesce(x->>'note',''))>500 then raise exception 'Nota massimo 500 caratteri' using errcode='22023';end if;
  v_field:=array_append(array_remove(v_field,v_out),v_in);v_used:=array_append(v_used,v_in);
  v_items:=v_items||jsonb_build_array(jsonb_build_object('id',v_event_id,'out_player_id',v_out,'in_player_id',v_in,
   'out_name',v_out_name,'in_name',v_in_name,'period',v_period,'period_minute',v_local,'extra_minute',v_extra,
   'minute',(v_period-1)*m.half_duration_minutes+v_local,'note',nullif(trim(x->>'note'),'')));
 end loop;
 insert into public.match_substitution_versions(match_id,revision,action,substitutions,snapshot,saved_by)
 values(m.id,m.substitutions_revision+1,'save',v_items,jsonb_build_object('lineup_version_id',l.id,'roster',m.game_roster_snapshot,'game_revision',m.game_revision+1),auth.uid()) returning id into v_version;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'substitutions_save',auth.uid(),jsonb_build_object('version_id',v_version,'items',v_items));
 update public.matches set substitutions_revision=substitutions_revision+1,active_substitution_version_id=v_version,game_revision=game_revision+1 where id=m.id;
 return v_version;
end $function$;

CREATE OR REPLACE FUNCTION public.match_tactical_plan_correct(p_match_id uuid, p_expected_revision bigint, p_expected_lineup_version uuid, p_data jsonb, p_expected_game_revision bigint, p_reason text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;
 v_id uuid;v_cap uuid;v_vice uuid;v_key text;v_values jsonb;v_pid uuid;v_limit integer;
 v_plan jsonb;v_players jsonb;
 v_keys text[]:=array['penalty_takers','free_for_far_right','free_for_far_left','free_for_near_right','free_for_near_left','free_against_central_wall','free_against_side_wall','corners_for_takers','corners_for_jumpers','corners_for_edge','corners_for_back','corners_against_marking','corners_against_post','corners_against_vertex','corners_against_edge','corners_against_high'];
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Scrittura piano non autorizzata' using errcode='42501';end if;
 m:=app_private.lock_match_game(p_match_id);
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Correzione consentita solo nel consuntivo aperto' using errcode='22023';end if;
 if m.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica' using errcode='PT409';end if;
 if length(coalesce(trim(p_reason),'')) not between 10 and 500 then raise exception 'Motivo della correzione: da 10 a 500 caratteri' using errcode='22023';end if;
 if m.tactical_plan_revision is distinct from p_expected_revision or m.active_lineup_version_id is distinct from p_expected_lineup_version then raise exception 'Piano o formazione cambiati. Ricarica' using errcode='PT409';end if;
 select * into l from public.match_lineup_versions where id=m.active_lineup_version_id and match_id=m.id and action='save';
 if not found then raise exception 'Salva prima la formazione' using errcode='22023';end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Piano non valido' using errcode='22023';end if;
 if exists(select 1 from jsonb_object_keys(p_data) x(k) where not(x.k=any(v_keys||array['captain_id','vice_captain_id','notes']))) then raise exception 'Sezione del piano non riconosciuta' using errcode='22023';end if;
 v_cap:=nullif(p_data->>'captain_id','')::uuid;v_vice:=nullif(p_data->>'vice_captain_id','')::uuid;
 if v_cap is not null and v_cap=v_vice then raise exception 'Capitano e vice devono essere diversi' using errcode='22023';end if;
 if v_vice is not null and v_cap is null then raise exception 'Scegli prima il capitano' using errcode='22023';end if;
 if v_cap is not null and not exists(select 1 from jsonb_array_elements(l.assignments_snapshot) x where x->>'player_id'=v_cap::text) then raise exception 'Il capitano deve essere fra i titolari assegnati' using errcode='22023';end if;
 if v_vice is not null and not exists(select 1 from jsonb_array_elements(m.game_roster_snapshot)p where p->>'player_id'=v_vice::text) then raise exception 'Il vice deve essere convocato' using errcode='22023';end if;
 if length(coalesce(p_data->>'notes',''))>2000 then raise exception 'Note massimo 2000 caratteri' using errcode='22023';end if;
 v_plan:=jsonb_build_object('captain_id',v_cap,'vice_captain_id',v_vice,'notes',nullif(trim(p_data->>'notes'),''));
 foreach v_key in array v_keys loop
  v_values:=coalesce(p_data->v_key,'[]'::jsonb);
  if jsonb_typeof(v_values)<>'array' then raise exception 'Sezione non valida: %',v_key using errcode='22023';end if;
  v_limit:=case v_key when 'penalty_takers' then 3 when 'free_against_central_wall' then 5
   when 'free_against_side_wall' then 2 when 'corners_for_takers' then 2 when 'corners_for_jumpers' then 6 when 'corners_for_edge' then 1
   when 'free_for_far_right' then 1 when 'free_for_far_left' then 1 when 'free_for_near_right' then 1 when 'free_for_near_left' then 1 else 11 end;
  if jsonb_array_length(v_values)>v_limit or (select count(distinct value) from jsonb_array_elements_text(v_values))<>jsonb_array_length(v_values) then
   raise exception 'Troppi giocatori o duplicati nella sezione %',v_key using errcode='22023';end if;
  for v_pid in select value::uuid from jsonb_array_elements_text(v_values) loop
   if not exists(select 1 from jsonb_array_elements(l.assignments_snapshot) x where x->>'player_id'=v_pid::text) then
    raise exception 'Un incarico è assegnato a un giocatore non titolare: rimuovilo o aggiorna la formazione' using errcode='22023';end if;
  end loop;
  v_plan:=v_plan||jsonb_build_object(v_key,v_values);
 end loop;
 -- Compiti simultanei nello stesso scenario non possono sovrapporsi.
 if exists(select 1 from jsonb_array_elements_text(v_plan->'corners_for_edge') e where exists(
 select 1 from jsonb_array_elements_text(v_plan->'corners_for_back') b where b.value=e.value)) then
 raise exception 'Angoli a favore: lo stesso giocatore non può essere al limite e dietro' using errcode='22023';end if;
 if (select count(*) from (
 select value from jsonb_array_elements_text(v_plan->'corners_against_marking') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_post') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_vertex') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_edge') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_high')) x)
 <> (select count(distinct value) from (
 select value from jsonb_array_elements_text(v_plan->'corners_against_marking') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_post') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_vertex') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_edge') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_high')) x) then
 raise exception 'Angoli contro: un giocatore non può occupare due compiti simultanei' using errcode='22023';end if;
 v_players:=m.game_roster_snapshot;
 insert into public.match_tactical_plan_versions(match_id,revision,lineup_version_id,action,plan,snapshot,saved_by)
 values(m.id,m.tactical_plan_revision+1,l.id,'save',v_plan,jsonb_build_object('players',v_players,'lineup_name',l.formation_snapshot->>'name'),auth.uid()) returning id into v_id;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'tactical_plan_correct',auth.uid(),jsonb_build_object('reason',trim(p_reason),'previous_version',m.active_tactical_plan_version_id,'new_version',v_id));
 update public.matches set tactical_plan_revision=tactical_plan_revision+1,active_tactical_plan_version_id=v_id,game_revision=game_revision+1,
 game_tactical_plan_snapshot=jsonb_build_object('version_id',v_id,'plan',v_plan,'snapshot',jsonb_build_object('players',v_players,'lineup_name',l.formation_snapshot->>'name')) where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_tactical_plan_correct_reset(p_match_id uuid, p_expected_revision bigint, p_expected_game_revision bigint, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Reset non autorizzato' using errcode='42501';end if;
 m:=app_private.lock_match_game(p_match_id);
 if m.game_initialized_at is null or m.game_finalized_at is not null or m.status<>'played' then raise exception 'Correzione consentita solo nel consuntivo aperto' using errcode='22023';end if;
 if m.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica' using errcode='PT409';end if;
 if length(coalesce(trim(p_reason),'')) not between 10 and 500 then raise exception 'Motivo della correzione: da 10 a 500 caratteri' using errcode='22023';end if;
 if m.active_tactical_plan_version_id is null then return;end if;
 if m.tactical_plan_revision is distinct from p_expected_revision then raise exception 'Piano cambiato. Ricarica' using errcode='PT409';end if;
 insert into public.match_tactical_plan_versions(match_id,revision,action,plan,snapshot,saved_by)
 values(m.id,m.tactical_plan_revision+1,'reset','{}'::jsonb,jsonb_build_object('previous_plan_id',m.active_tactical_plan_version_id),auth.uid());
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'tactical_plan_correct_reset',auth.uid(),jsonb_build_object('reason',trim(p_reason),'previous_version',m.active_tactical_plan_version_id));
 update public.matches set active_tactical_plan_version_id=null,game_tactical_plan_snapshot=null,tactical_plan_revision=tactical_plan_revision+1,game_revision=game_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_tactical_plan_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v public.match_tactical_plan_versions%rowtype;l public.match_lineup_versions%rowtype;
 v_players jsonb;v_history jsonb;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Piano tattico non autorizzato' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=m.season_id and s.team_id=m.team_id) then raise exception 'Società incoerente';end if;
 select * into v from public.match_tactical_plan_versions where id=m.active_tactical_plan_version_id and match_id=m.id;
 select * into l from public.match_lineup_versions where id=m.active_lineup_version_id and match_id=m.id and action='save';
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number) order by c.display_name_snapshot,c.player_id),'[]'::jsonb)
 into v_players from public.match_convocations c where c.match_id=m.id and c.is_active;
 select coalesce(jsonb_agg(to_jsonb(h) order by revision desc),'[]'::jsonb) into v_history from(
 select revision,action,saved_at from public.match_tactical_plan_versions where match_id=m.id order by revision desc limit 5) h;
 if m.game_initialized_at is not null then v_players:=coalesce(m.game_roster_snapshot,'[]'::jsonb);end if;
 return jsonb_build_object('game_correction',m.game_initialized_at is not null,'game_revision',m.game_revision,'revision',m.tactical_plan_revision,'lineup_version_id',m.active_lineup_version_id,
 'players',v_players,'starters',coalesce(l.assignments_snapshot,'[]'::jsonb),'plan',coalesce(v.plan,'{}'::jsonb),
 'saved_players',coalesce(v.snapshot->'players','[]'::jsonb),'history',v_history,'has_saved',v.id is not null,
 'stale',v.id is not null and v.lineup_version_id is distinct from m.active_lineup_version_id,
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.active_lineup_version_id is not null and (
 (m.game_initialized_at is null and m.status in ('scheduled','postponed') and not app_private.match_has_result_records(m.id))
 or (m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played')));

end $function$;

CREATE OR REPLACE FUNCTION public.match_tactical_plan_reset(p_match_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Reset non autorizzato' using errcode='42501';end if;
 if m.status not in ('scheduled','postponed') or app_private.match_has_result_records(m.id) then raise exception 'Piano già congelato o partita non modificabile' using errcode='22023';end if;
 if m.active_tactical_plan_version_id is null then return;end if;
 if m.tactical_plan_revision is distinct from p_expected_revision then raise exception 'Piano cambiato. Ricarica' using errcode='PT409';end if;
 insert into public.match_tactical_plan_versions(match_id,revision,action,plan,snapshot,saved_by)
 values(m.id,m.tactical_plan_revision+1,'reset','{}'::jsonb,jsonb_build_object('previous_plan_id',m.active_tactical_plan_version_id),auth.uid());
 update public.matches set active_tactical_plan_version_id=null,tactical_plan_revision=tactical_plan_revision+1 where id=m.id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_tactical_plan_save(p_match_id uuid, p_expected_revision bigint, p_expected_lineup_version uuid, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;l public.match_lineup_versions%rowtype;
 v_id uuid;v_cap uuid;v_vice uuid;v_key text;v_values jsonb;v_pid uuid;v_limit integer;
 v_plan jsonb;v_players jsonb;
 v_keys text[]:=array['penalty_takers','free_for_far_right','free_for_far_left','free_for_near_right','free_for_near_left','free_against_central_wall','free_against_side_wall','corners_for_takers','corners_for_jumpers','corners_for_edge','corners_for_back','corners_against_marking','corners_against_post','corners_against_vertex','corners_against_edge','corners_against_high'];
begin
 select * into m from public.matches where id=p_match_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,true) then raise exception 'Scrittura piano non autorizzata' using errcode='42501';end if;
 if m.status not in ('scheduled','postponed') or app_private.match_has_result_records(m.id) then raise exception 'Piano modificabile solo prima del consuntivo' using errcode='22023';end if;
 if m.tactical_plan_revision is distinct from p_expected_revision or m.active_lineup_version_id is distinct from p_expected_lineup_version then raise exception 'Piano o formazione cambiati. Ricarica' using errcode='PT409';end if;
 select * into l from public.match_lineup_versions where id=m.active_lineup_version_id and match_id=m.id and action='save';
 if not found then raise exception 'Salva prima la formazione' using errcode='22023';end if;
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Piano non valido' using errcode='22023';end if;
 if exists(select 1 from jsonb_object_keys(p_data) x(k) where not(x.k=any(v_keys||array['captain_id','vice_captain_id','notes']))) then raise exception 'Sezione del piano non riconosciuta' using errcode='22023';end if;
 v_cap:=nullif(p_data->>'captain_id','')::uuid;v_vice:=nullif(p_data->>'vice_captain_id','')::uuid;
 if v_cap is not null and v_cap=v_vice then raise exception 'Capitano e vice devono essere diversi' using errcode='22023';end if;
 if v_vice is not null and v_cap is null then raise exception 'Scegli prima il capitano' using errcode='22023';end if;
 if v_cap is not null and not exists(select 1 from jsonb_array_elements(l.assignments_snapshot) x where x->>'player_id'=v_cap::text) then raise exception 'Il capitano deve essere fra i titolari assegnati' using errcode='22023';end if;
 if v_vice is not null and not exists(select 1 from public.match_convocations where match_id=m.id and player_id=v_vice and is_active) then raise exception 'Il vice deve essere convocato' using errcode='22023';end if;
 if length(coalesce(p_data->>'notes',''))>2000 then raise exception 'Note massimo 2000 caratteri' using errcode='22023';end if;
 v_plan:=jsonb_build_object('captain_id',v_cap,'vice_captain_id',v_vice,'notes',nullif(trim(p_data->>'notes'),''));
 foreach v_key in array v_keys loop
  v_values:=coalesce(p_data->v_key,'[]'::jsonb);
  if jsonb_typeof(v_values)<>'array' then raise exception 'Sezione non valida: %',v_key using errcode='22023';end if;
  v_limit:=case v_key when 'penalty_takers' then 3 when 'free_against_central_wall' then 5
   when 'free_against_side_wall' then 2 when 'corners_for_takers' then 2 when 'corners_for_jumpers' then 6 when 'corners_for_edge' then 1
   when 'free_for_far_right' then 1 when 'free_for_far_left' then 1 when 'free_for_near_right' then 1 when 'free_for_near_left' then 1 else 11 end;
  if jsonb_array_length(v_values)>v_limit or (select count(distinct value) from jsonb_array_elements_text(v_values))<>jsonb_array_length(v_values) then
   raise exception 'Troppi giocatori o duplicati nella sezione %',v_key using errcode='22023';end if;
  for v_pid in select value::uuid from jsonb_array_elements_text(v_values) loop
   if not exists(select 1 from jsonb_array_elements(l.assignments_snapshot) x where x->>'player_id'=v_pid::text) then
    raise exception 'Un incarico è assegnato a un giocatore non titolare: rimuovilo o aggiorna la formazione' using errcode='22023';end if;
  end loop;
  v_plan:=v_plan||jsonb_build_object(v_key,v_values);
 end loop;
 -- Compiti simultanei nello stesso scenario non possono sovrapporsi.
 if exists(select 1 from jsonb_array_elements_text(v_plan->'corners_for_edge') e where exists(
 select 1 from jsonb_array_elements_text(v_plan->'corners_for_back') b where b.value=e.value)) then
 raise exception 'Angoli a favore: lo stesso giocatore non può essere al limite e dietro' using errcode='22023';end if;
 if (select count(*) from (
 select value from jsonb_array_elements_text(v_plan->'corners_against_marking') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_post') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_vertex') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_edge') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_high')) x)
 <> (select count(distinct value) from (
 select value from jsonb_array_elements_text(v_plan->'corners_against_marking') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_post') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_vertex') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_edge') union all
 select value from jsonb_array_elements_text(v_plan->'corners_against_high')) x) then
 raise exception 'Angoli contro: un giocatore non può occupare due compiti simultanei' using errcode='22023';end if;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',c.player_id,'name',c.display_name_snapshot,'shirt_number',c.shirt_number) order by c.display_name_snapshot),'[]'::jsonb)
 into v_players from public.match_convocations c where c.match_id=m.id and c.is_active;
 insert into public.match_tactical_plan_versions(match_id,revision,lineup_version_id,action,plan,snapshot,saved_by)
 values(m.id,m.tactical_plan_revision+1,l.id,'save',v_plan,jsonb_build_object('players',v_players,'lineup_name',l.formation_snapshot->>'name'),auth.uid()) returning id into v_id;
 update public.matches set tactical_plan_revision=tactical_plan_revision+1,active_tactical_plan_version_id=v_id where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_timeline_order_get(p_match_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;v public.match_timeline_order_versions%rowtype;groups jsonb;g jsonb;items jsonb;result jsonb:='[]'::jsonb;valid boolean;
begin
 select * into m from public.matches where id=p_match_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(m.season_id,false) then raise exception 'Timeline non autorizzata' using errcode='42501';end if;
 if not exists(select 1 from public.seasons where id=m.season_id and team_id=m.team_id) then raise exception 'Società incoerente';end if;
 groups:=app_private.timeline_groups(m.id);
 select * into v from public.match_timeline_order_versions where id=m.active_timeline_order_version_id and match_id=m.id;
 valid:=v.id is not null and v.game_revision=m.game_revision;
 for g in select value from jsonb_array_elements(groups) loop
  if valid then
   select coalesce(jsonb_agg(x order by o.n),'[]'::jsonb) into items from jsonb_array_elements(g->'events')x
   join jsonb_array_elements_text(v.orders->(g->>'key')) with ordinality o(ref,n) on o.ref=x->>'ref';
   g:=jsonb_set(g,'{events}',items);
  end if;
  result:=result||jsonb_build_array(g);
 end loop;
 return jsonb_build_object('initialized',m.game_initialized_at is not null,'game_revision',m.game_revision,'half_minutes',m.half_duration_minutes,
 'groups',result,'confirmed',valid,'stale',v.id is not null and not valid,
 'can_manage',app_private.roster_allowed(m.season_id,true) and m.game_initialized_at is not null and m.game_finalized_at is null and m.status='played');
end $function$;

CREATE OR REPLACE FUNCTION public.match_timeline_order_save(p_match_id uuid, p_expected_game_revision bigint, p_orders jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m public.matches%rowtype;groups jsonb;g jsonb;refs jsonb;v_id uuid;
begin
 m:=app_private.lock_match_game(p_match_id);
 if m.game_revision is distinct from p_expected_game_revision then raise exception 'Consuntivo cambiato. Ricarica prima di confermare l’ordine' using errcode='PT409';end if;
 if p_orders is null or jsonb_typeof(p_orders)<>'object' then raise exception 'Ordine non valido' using errcode='22023';end if;
 groups:=app_private.timeline_groups(m.id);
 if jsonb_array_length(groups)=0 then raise exception 'Non ci sono eventi nello stesso minuto da ordinare' using errcode='22023';end if;
 if (select count(*) from jsonb_object_keys(p_orders))<>jsonb_array_length(groups) then raise exception 'Devi confermare tutti i gruppi correnti, senza gruppi aggiuntivi' using errcode='22023';end if;
 for g in select value from jsonb_array_elements(groups) loop
  if not(g->>'stable_refs')::boolean then raise exception 'Salva nuovamente i cambi dal pannello sostituzioni per assegnare ID stabili, poi ricarica' using errcode='22023';end if;
  refs:=p_orders->(g->>'key');
  if refs is null or jsonb_typeof(refs)<>'array' then raise exception 'Manca l’ordine di un gruppo' using errcode='22023';end if;
  if jsonb_array_length(refs)<>jsonb_array_length(g->'events')
   or (select count(distinct value) from jsonb_array_elements_text(refs))<>jsonb_array_length(refs)
   or exists(select 1 from jsonb_array_elements_text(refs)t where not exists(select 1 from jsonb_array_elements(g->'events')e where e->>'ref'=t.value)) then
   raise exception 'Il gruppo deve contenere esattamente gli eventi attivi, una sola volta ciascuno' using errcode='22023';end if;
 end loop;
 insert into public.match_timeline_order_versions(match_id,game_revision,orders,saved_by)
 values(m.id,m.game_revision+1,p_orders,auth.uid()) returning id into v_id;
 insert into public.match_game_changes(match_id,revision,action,changed_by,snapshot)
 values(m.id,m.game_revision+1,'timeline_order_save',auth.uid(),jsonb_build_object('version_id',v_id,'orders',p_orders));
 update public.matches set active_timeline_order_version_id=v_id,game_revision=game_revision+1 where id=m.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.matches_list(p_season_id uuid, p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_items jsonb;v_comp jsonb;v_more boolean;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Partite non autorizzate' using errcode='42501';end if;
 if p_from is null or p_to is null or p_to<p_from or p_to-p_from>366 then raise exception 'Periodo massimo 367 giorni inclusi' using errcode='22023';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'name',c.name) order by c.name),'[]'::jsonb) into v_comp
 from public.competitions c where c.season_id=p_season_id and c.team_id=v_team;
 with limited as(select m.*,c.name competition_name from public.matches m
 left join public.competitions c on c.id=m.competition_id and c.season_id=m.season_id and c.team_id=m.team_id
 where m.season_id=p_season_id and m.team_id=v_team and m.match_date between p_from and p_to
 order by m.match_date desc,m.kickoff_time desc nulls last,m.id limit 201),
 numbered as(select l.*,row_number() over(order by match_date desc,kickoff_time desc nulls last,id) n from limited l)
 select coalesce(jsonb_agg(to_jsonb(numbered)-'n'-'create_payload'-'create_request_id' order by match_date desc,kickoff_time desc nulls last,id) filter(where n<=200),'[]'::jsonb),count(*)>200
 into v_items,v_more from numbered;
 return jsonb_build_object('items',v_items,'competitions',v_comp,'has_more',v_more,'can_manage',app_private.roster_allowed(p_season_id,true));
end $function$;

CREATE OR REPLACE FUNCTION public.player_photo_finalize(p_context_id uuid, p_media_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare f public.media_files%rowtype;v_player uuid;v_identity uuid;v_metadata jsonb;
begin
 if auth.uid() is null or not app_private.photo_allowed(p_context_id,true) then raise exception 'Operazione non autorizzata' using errcode='42501';end if;
 select pl.id,pl.athlete_identity_id into strict v_player,v_identity
 from public.season_players sp join public.players pl on pl.id=sp.player_id where sp.id=p_context_id;
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 -- Ricontrolla dopo il lock: un trasferimento può essere terminato nell'attesa.
 if not app_private.photo_allowed(p_context_id,true) then raise exception 'Appartenenza non più valida';end if;
 select * into strict f from public.media_files where id=p_media_id for update;
 if f.owner_id<>v_player or f.bucket_id is distinct from 'player-photos' or f.category is distinct from 'profile'
 or f.uploaded_by is distinct from auth.uid() then raise exception 'Foto non autorizzata';end if;
 if f.photo_upload_state='ready' then return;end if;
 if f.photo_upload_state is distinct from 'pending' then raise exception 'Stato foto non valido';end if;
 select metadata into v_metadata from storage.objects where bucket_id='player-photos' and name=f.storage_path;
 if not found then raise exception 'File non ancora caricato';end if;
 if (v_metadata->>'size')::bigint is distinct from f.file_size_bytes then raise exception 'Dimensione del file non corrispondente';end if;
 update public.media_files set is_current=false
 where owner_type='player' and owner_id=v_player and category='profile' and is_current;
 update public.media_files set photo_upload_state='ready',is_current=true where id=f.id;
end $function$;

CREATE OR REPLACE FUNCTION public.player_photo_list(p_context_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null or not app_private.photo_allowed(p_context_id,false) then raise exception 'Foto non autorizzate' using errcode='42501';end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.is_current desc,q.created_at desc),'[]'::jsonb) into result from (
 select f.id,f.storage_path,f.is_current,f.created_at
 from public.media_files f join public.season_players sp on sp.player_id=f.owner_id
 where sp.id=p_context_id and f.owner_type='player' and f.category='profile'
 and f.bucket_id='player-photos' and f.photo_upload_state='ready'
 order by f.is_current desc,f.created_at desc limit 50) q;
 return result;
end $function$;

CREATE OR REPLACE FUNCTION public.player_photo_reserve(p_context_id uuid, p_file_name text, p_mime text, p_size bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_player uuid;v_team uuid;v_id uuid:=gen_random_uuid();v_path text;v_ext text;
begin
 if auth.uid() is null or not app_private.photo_allowed(p_context_id,true) then raise exception 'Caricamento non autorizzato' using errcode='42501';end if;
 if p_size is null or p_size<1 or p_size>5242880 then raise exception 'Dimensione massima 5 MiB';end if;
 v_ext:=case p_mime when 'image/jpeg' then 'jpg' when 'image/png' then 'png' when 'image/webp' then 'webp' else null end;
 if v_ext is null then raise exception 'Formato non consentito';end if;
 if nullif(trim(p_file_name),'') is null or length(p_file_name)>255 then raise exception 'Nome file non valido';end if;
 select pl.id,pl.team_id into strict v_player,v_team from public.season_players sp join public.players pl on pl.id=sp.player_id where sp.id=p_context_id;
 -- Serializza prenotazioni per questo utente e limita i tentativi pendenti.
 perform 1 from public.profiles where id=auth.uid() for update;
 if (select count(*) from public.media_files where uploaded_by=auth.uid() and photo_upload_state='pending')>=10 then
 raise exception 'Troppi caricamenti incompleti: richiedere pulizia amministrativa';end if;
 v_path:=v_team::text||'/'||v_player::text||'/'||v_id::text||'.'||v_ext;
 insert into public.media_files(id,team_id,owner_type,owner_id,media_type,category,file_name,
 storage_path,bucket_id,mime_type,file_size_bytes,visibility,is_current,uploaded_by,photo_upload_state,photo_context_id)
 values(v_id,v_team,'player',v_player,'image','profile',p_file_name,v_path,'player-photos',p_mime,p_size,'private',false,auth.uid(),'pending',p_context_id);
 return jsonb_build_object('id',v_id,'path',v_path);
end $function$;

CREATE OR REPLACE FUNCTION public.player_photo_set_current(p_context_id uuid, p_media_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_player uuid;v_identity uuid;
begin
 if auth.uid() is null or not app_private.photo_allowed(p_context_id,true) then raise exception 'Modifica non autorizzata' using errcode='42501';end if;
 select pl.id,pl.athlete_identity_id into strict v_player,v_identity
 from public.season_players sp join public.players pl on pl.id=sp.player_id where sp.id=p_context_id;
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 if not app_private.photo_allowed(p_context_id,true) then raise exception 'Appartenenza non più valida';end if;
 perform 1 from public.media_files f where f.id=p_media_id and f.owner_id=v_player and f.owner_type='player'
 and f.category='profile' and f.bucket_id='player-photos' and f.photo_upload_state='ready';
 if not found then raise exception 'Foto non disponibile';end if;
 update public.media_files set is_current=false where owner_id=v_player and owner_type='player' and category='profile' and is_current;
 update public.media_files set is_current=true where id=p_media_id;
end $function$;

CREATE OR REPLACE FUNCTION public.player_photo_storage_allowed(p_path text, p_write boolean)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select auth.uid() is not null and exists(
 select 1 from public.media_files f
 where f.storage_path=p_path and f.bucket_id='player-photos'
 and f.owner_type='player' and f.category='profile'
 and (
  (p_write and f.photo_upload_state='pending' and f.uploaded_by=auth.uid()
   and f.created_at>now()-interval '1 hour' and app_private.photo_allowed(f.photo_context_id,true))
  or (not p_write and f.photo_upload_state='ready' and exists(
   select 1 from public.season_players sp where sp.player_id=f.owner_id
   and app_private.photo_allowed(sp.id,false)))
 ));
$function$;

CREATE OR REPLACE FUNCTION public.player_roles_get(p_context_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sp public.season_players%rowtype;v_catalog jsonb;v_edit boolean;
begin
 select * into sp from public.season_players where id=p_context_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(sp.season_id,false) then
 raise exception 'Ruoli non disponibili' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s join public.players pl on pl.id=sp.player_id and pl.team_id=s.team_id
 join public.player_registrations r on r.id=sp.registration_id and r.player_id=pl.id and r.team_id=s.team_id where s.id=sp.season_id) then raise exception 'Dati societari incoerenti';end if;
 v_catalog:=public.tactical_roles_list(sp.season_id);
 v_edit:=app_private.roster_allowed(sp.season_id,true) and exists(select 1 from public.player_registrations r
 where r.id=sp.registration_id and r.status='confirmed'
 and daterange(r.valid_from,r.valid_to,'[)') @> (now() at time zone 'Europe/Rome')::date);
 return jsonb_build_object('primary_role_id',sp.role_id,'secondary_role_id',sp.secondary_role_id,
 'individual_instructions',sp.custom_role,'version',sp.updated_at,'can_edit',v_edit,'roles',v_catalog->'roles');
end $function$;

CREATE OR REPLACE FUNCTION public.player_roles_save(p_context_id uuid, p_primary_role_id uuid, p_secondary_role_id uuid, p_individual_instructions text, p_expected_version timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sp public.season_players%rowtype;v_team uuid;v_identity uuid;v_role uuid;
begin
 select * into sp from public.season_players where id=p_context_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(sp.season_id,true) then raise exception 'Modifica non autorizzata' using errcode='42501';end if;
 select s.team_id,pl.athlete_identity_id into strict v_team,v_identity
 from public.seasons s join public.players pl on pl.id=sp.player_id and pl.team_id=s.team_id where s.id=sp.season_id;
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 perform 1 from public.player_registrations r where r.id=sp.registration_id and r.player_id=sp.player_id and r.team_id=v_team
 and r.status='confirmed' and daterange(r.valid_from,r.valid_to,'[)') @> (now() at time zone 'Europe/Rome')::date for share;
 if not found then raise exception 'Appartenenza non valida: sola lettura';end if;
 select * into strict sp from public.season_players where id=p_context_id for update;
 if sp.updated_at is distinct from p_expected_version then raise exception 'Scheda aggiornata da un altro operatore. Chiudi e riapri.' using errcode='PT409';end if;
 if p_primary_role_id is not null and p_primary_role_id=p_secondary_role_id then raise exception 'Primario e secondario devono essere diversi';end if;
 if p_primary_role_id is null and p_secondary_role_id is not null then raise exception 'Scegli prima il ruolo primario';end if;
 if length(coalesce(p_individual_instructions,''))>2000 then raise exception 'Massimo 2000 caratteri per istruzioni individuali';end if;
 foreach v_role in array array[p_primary_role_id,p_secondary_role_id] loop
  if v_role is not null then
   perform 1 from public.role_definitions r where r.id=v_role and (r.team_id=v_team or (r.team_id is null and r.is_system)) for share;
   if not found then raise exception 'Ruolo non disponibile nella società' using errcode='42501';end if;
  end if;
 end loop;
 update public.season_players set role_id=p_primary_role_id,secondary_role_id=p_secondary_role_id,
 custom_role=nullif(trim(p_individual_instructions),'') where id=p_context_id;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_attach_existing(p_season_id uuid, p_player_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid; v_reg uuid; v_id uuid; v_identity uuid;
 v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Non autorizzato' using errcode='42501'; end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 select athlete_identity_id into v_identity from public.players where id=p_player_id and team_id=v_team and is_active;
 if v_identity is null then raise exception 'Giocatore non disponibile'; end if;
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 select r.id into v_reg from public.player_registrations r where r.player_id=p_player_id
 and r.team_id=v_team and r.status='confirmed' and daterange(r.valid_from,r.valid_to,'[)') @> v_today;
 if v_reg is null then raise exception 'Appartenenza alla società non valida oggi'; end if;
 insert into public.season_players(season_id,player_id,registration_id,status,joined_on)
 values(p_season_id,p_player_id,v_reg,'active',v_today)
 on conflict(season_id,player_id) do nothing returning id into v_id;
 if v_id is null then select id into v_id from public.season_players where season_id=p_season_id and player_id=p_player_id; end if;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_create(p_season_id uuid, p_first_name text, p_last_name text, p_birth_date date DEFAULT NULL::date, p_preferred_foot text DEFAULT NULL::text, p_shirt_number integer DEFAULT NULL::integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid; v_person uuid; v_player uuid; v_identity uuid; v_reg uuid;
 v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then
 raise exception 'Inserimento non autorizzato' using errcode='42501'; end if;
 if nullif(trim(p_first_name),'') is null or nullif(trim(p_last_name),'') is null
 or length(trim(p_first_name))>100 or length(trim(p_last_name))>100 then
 raise exception 'Nome e cognome obbligatori, massimo 100 caratteri'; end if;
 if p_birth_date>v_today then raise exception 'Data di nascita futura'; end if;
 if p_preferred_foot is not null and p_preferred_foot not in ('right','left','both') then raise exception 'Piede non valido'; end if;
 if p_shirt_number is not null and p_shirt_number not between 1 and 999 then raise exception 'Numero maglia non valido'; end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 insert into app_private.athlete_identities default values returning id into v_identity;
 insert into public.people(team_id,first_name,last_name,birth_date)
 values(v_team,trim(p_first_name),trim(p_last_name),p_birth_date) returning id into v_person;
 insert into public.players(person_id,team_id,athlete_identity_id,preferred_foot,is_active)
 values(v_person,v_team,v_identity,p_preferred_foot,true) returning id into v_player;
 insert into public.player_registrations(athlete_identity_id,player_id,team_id,valid_from)
 values(v_identity,v_player,v_team,v_today) returning id into v_reg;
 insert into public.season_players(season_id,player_id,registration_id,shirt_number,status,joined_on)
 values(p_season_id,v_player,v_reg,p_shirt_number,'active',v_today);
 return v_player;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_detail(p_season_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sp public.season_players%rowtype; pl public.players%rowtype;
 pe public.people%rowtype; r public.player_registrations%rowtype;
 v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 select * into sp from public.season_players where id=p_season_player_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(sp.season_id,false) then
 raise exception 'Scheda non disponibile' using errcode='42501'; end if;
 select * into strict pl from public.players where id=sp.player_id;
 select * into strict pe from public.people where id=pl.person_id;
 select * into strict r from public.player_registrations where id=sp.registration_id;
 if not exists(select 1 from public.seasons s where s.id=sp.season_id and s.team_id=pl.team_id and s.team_id=pe.team_id and s.team_id=r.team_id) then
 raise exception 'Collegamenti societari incoerenti'; end if;
 return jsonb_build_object(
 'season_player_id',sp.id,'first_name',pe.first_name,'last_name',pe.last_name,
 'birth_date',pe.birth_date,'preferred_foot',pl.preferred_foot,'shirt_number',sp.shirt_number,
 'status',sp.status,'valid_from',r.valid_from,'valid_to',r.valid_to,
 'person_version',pe.updated_at,'player_version',pl.updated_at,'roster_version',sp.updated_at,
 'can_edit',app_private.roster_allowed(sp.season_id,true) and r.status='confirmed'
 and daterange(r.valid_from,r.valid_to,'[)') @> v_today);
end $function$;

CREATE OR REPLACE FUNCTION public.roster_list(p_season_id uuid)
 RETURNS TABLE(season_player_id uuid, player_id uuid, first_name text, last_name text, birth_date date, preferred_foot text, shirt_number integer, status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Non autorizzato' using errcode='42501'; end if;
 return query select sp.id,pl.id,pe.first_name,pe.last_name,pe.birth_date,pl.preferred_foot,sp.shirt_number,
 case when r.valid_to<=(now() at time zone 'Europe/Rome')::date then 'left' else sp.status end
 from public.season_players sp join public.seasons s on s.id=sp.season_id
 join public.players pl on pl.id=sp.player_id and pl.team_id=s.team_id
 join public.people pe on pe.id=pl.person_id and pe.team_id=s.team_id
 join public.player_registrations r on r.id=sp.registration_id
 where sp.season_id=p_season_id order by pe.last_name,pe.first_name,pl.id;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_list_with_kpis(p_season_id uuid)
 RETURNS TABLE(season_player_id uuid, player_id uuid, first_name text, last_name text, birth_date date, preferred_foot text, shirt_number integer, status text, appearances bigint, goals bigint, assists bigint, yellow_cards bigint, average_rating numeric, recorded_matches bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then
 raise exception 'Rosa non autorizzata' using errcode='42501'; end if;
 return query
 select r.season_player_id,r.player_id,r.first_name,r.last_name,r.birth_date,
 r.preferred_foot,r.shirt_number,r.status,
 case when k.n=0 then null::bigint else k.pres end,
 case when k.n=0 then null::bigint else k.g end,
 case when k.n=0 then null::bigint else k.a end,
 case when k.n=0 then null::bigint else k.y end,
 k.vote,k.n
 from public.roster_list(p_season_id) r
 cross join lateral (
  select count(*) as n,count(*) filter(where coalesce(st.participated,st.minutes_played>0)) as pres,
   sum(st.goals)::bigint as g,sum(st.assists)::bigint as a,
   sum(st.yellow_cards)::bigint as y,round(avg(case when st.finalization_id is not null then assessment_vote.rating else st.rating end),2) as vote
  from public.player_match_stats st
  join public.matches m on m.id=st.match_id
  join public.seasons se on se.id=m.season_id and se.team_id=m.team_id
  join public.players pl on pl.id=st.player_id and pl.team_id=m.team_id
  left join lateral(
   select (entry.value->>'rating')::numeric as rating
   from public.match_assessment_versions av
   cross join lateral jsonb_array_elements(av.payload->'players')entry(value)
   where av.id=m.active_assessment_version_id and av.match_id=m.id and av.finalization_id=m.active_game_finalization_id
   and m.game_finalized_at is not null and entry.value->>'player_id'=st.player_id::text
  )assessment_vote on true
  where st.player_id=r.player_id and m.season_id=p_season_id and m.status='played'
  and (st.finalization_id is null or (m.game_finalized_at is not null and m.active_game_finalization_id=st.finalization_id))
 ) k
 order by r.last_name,r.first_name,r.player_id;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_list_with_kpis_v2(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Rosa non autorizzata' using errcode='42501';end if;
 select coalesce(jsonb_agg(to_jsonb(base)||jsonb_build_object(
 'red_cards',case when red.n=0 then null else red.total end,
 'training_attendance_pct',case when att.total=0 then null else round(100.0*att.present/att.total,1) end,
 'training_eligible',att.total,'training_recorded',att.total,'training_present',att.present
 ) order by base.last_name,base.first_name,base.player_id),'[]'::jsonb) into result
 from public.roster_list_with_kpis(p_season_id) base
 join public.season_players sp on sp.id=base.season_player_id join public.seasons se on se.id=sp.season_id
 cross join lateral (
 select count(*) n,sum(st.red_cards) total from public.player_match_stats st join public.matches m on m.id=st.match_id
 where st.player_id=base.player_id and m.season_id=p_season_id and m.team_id=se.team_id and m.status='played'
 and (st.finalization_id is null or (m.game_finalized_at is not null and m.active_game_finalization_id=st.finalization_id))
 ) red
 cross join lateral (
 select count(*) total,count(*) filter(where cr.status in ('present','late')) present
 from public.training_attendance_closure_rows cr
 join public.training_attendance_closures c on c.id=cr.closure_id and c.reopened_at is null
 join public.trainings t on t.id=c.training_id and t.active_attendance_closure_id=c.id
 where cr.season_player_id=sp.id and cr.player_id=sp.player_id and t.season_id=p_season_id
 and t.team_id=se.team_id and t.session_status='completed' and t.attendance_finalized_at is not null
 and t.attendance_finalized_at<=now()
 ) att;
 return result;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_list_with_roles(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then
 raise exception 'Rosa non autorizzata' using errcode='42501';end if;
 select coalesce(jsonb_agg(base.item||jsonb_build_object(
  'primary_role_id',pr.id,'primary_role_name',pr.name,'primary_role_code',pr.code,'primary_role_group',pr.position_group,
  'secondary_role_id',sr.id,'secondary_role_name',sr.name,'secondary_role_code',sr.code,'secondary_role_group',sr.position_group
 ) order by base.item->>'last_name',base.item->>'first_name',base.item->>'player_id'),'[]'::jsonb)
 into result
 from jsonb_array_elements(public.roster_list_with_kpis_v2(p_season_id)) as base(item)
 join public.season_players sp on sp.id=(base.item->>'season_player_id')::uuid
 join public.seasons s on s.id=sp.season_id and s.id=p_season_id
 left join public.role_definitions pr on pr.id=sp.role_id and (pr.team_id=s.team_id or (pr.team_id is null and pr.is_system))
 left join public.role_definitions sr on sr.id=sp.secondary_role_id and (sr.team_id=s.team_id or (sr.team_id is null and sr.is_system));
 return result;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_search_existing(p_season_id uuid, p_query text)
 RETURNS TABLE(player_id uuid, first_name text, last_name text, birth_date date)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid; v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Non autorizzato' using errcode='42501'; end if;
 if length(trim(coalesce(p_query,'')))<2 then return; end if;
 if length(p_query)>100 then raise exception 'Ricerca troppo lunga'; end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 return query select pl.id,pe.first_name,pe.last_name,pe.birth_date
 from public.players pl join public.people pe on pe.id=pl.person_id and pe.team_id=pl.team_id
 where pl.team_id=v_team and pl.is_active
 and exists(select 1 from public.player_registrations r where r.player_id=pl.id
 and r.status='confirmed' and daterange(r.valid_from,r.valid_to,'[)') @> v_today)
 and position(lower(trim(p_query)) in lower(pe.last_name||' '||pe.first_name||' '||pe.last_name))>0
 and not exists(select 1 from public.season_players sp where sp.season_id=p_season_id and sp.player_id=pl.id)
 order by pe.last_name,pe.first_name,pl.id limit 50;
end $function$;

CREATE OR REPLACE FUNCTION public.roster_update(p_season_player_id uuid, p_first_name text, p_last_name text, p_birth_date date, p_preferred_foot text, p_shirt_number integer, p_person_version timestamp with time zone, p_player_version timestamp with time zone, p_roster_version timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sp public.season_players%rowtype; pl public.players%rowtype;
 pe public.people%rowtype; r public.player_registrations%rowtype;
 v_identity uuid; v_today date := (now() at time zone 'Europe/Rome')::date;
begin
 select * into sp from public.season_players where id=p_season_player_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(sp.season_id,true) then
 raise exception 'Modifica non autorizzata' using errcode='42501'; end if;
 select athlete_identity_id into strict v_identity from public.players where id=sp.player_id;
 -- Stesso primo lock dei trasferimenti per non modificare una scheda durante il passaggio.
 perform 1 from app_private.athlete_identities where id=v_identity for update;
 select * into strict r from public.player_registrations where id=sp.registration_id for share;
 if r.status<>'confirmed' or not(daterange(r.valid_from,r.valid_to,'[)') @> v_today) then
 raise exception 'Scheda storica: modifica ordinaria non consentita'; end if;
 select * into strict pl from public.players where id=sp.player_id for update;
 select * into strict pe from public.people where id=pl.person_id for update;
 select * into strict sp from public.season_players where id=p_season_player_id for update;
 if not exists(select 1 from public.seasons s where s.id=sp.season_id and s.team_id=pl.team_id and s.team_id=pe.team_id and s.team_id=r.team_id) then raise exception 'Collegamenti societari incoerenti'; end if;
 if pe.updated_at is distinct from p_person_version or pl.updated_at is distinct from p_player_version or sp.updated_at is distinct from p_roster_version then
 raise exception 'La scheda è stata aggiornata da un altro operatore. Chiudi e riapri la scheda.' using errcode='PT409'; end if;
 if nullif(trim(p_first_name),'') is null or nullif(trim(p_last_name),'') is null or length(trim(p_first_name))>100 or length(trim(p_last_name))>100 then raise exception 'Nome e cognome obbligatori, massimo 100 caratteri'; end if;
 if p_birth_date>v_today then raise exception 'Data di nascita futura'; end if;
 if p_preferred_foot is not null and p_preferred_foot not in ('right','left','both') then raise exception 'Piede non valido'; end if;
 if p_shirt_number is not null and p_shirt_number not between 1 and 999 then raise exception 'Numero maglia non valido'; end if;
 update public.people set first_name=trim(p_first_name),last_name=trim(p_last_name),birth_date=p_birth_date where id=pe.id;
 update public.players set preferred_foot=p_preferred_foot where id=pl.id;
 update public.season_players set shirt_number=p_shirt_number where id=sp.id;
end $function$;

CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ begin new.updated_at = now(); return new; end; $function$;

CREATE OR REPLACE FUNCTION public.tactical_formation_create(p_season_id uuid, p_request_id uuid, p_name text, p_description text, p_positions jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_id uuid;v_payload jsonb;f public.formations%rowtype;slot jsonb;v_x numeric;v_y numeric;v_order integer:=0;v_keepers integer:=0;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Creazione modulo non autorizzata' using errcode='42501';end if;
 if p_request_id is null or nullif(trim(p_name),'') is null or length(p_name)>80 or length(coalesce(p_description,''))>2000 then raise exception 'Nome obbligatorio (80), descrizione massimo 2000 caratteri' using errcode='22023';end if;
 if p_positions is null or jsonb_typeof(p_positions)<>'array' then raise exception 'Posizioni non valide' using errcode='22023';end if;
 if jsonb_array_length(p_positions) not between 5 and 11 then raise exception 'Da 5 a 11 posizioni in questa versione' using errcode='22023';end if;
 if (select count(distinct upper(trim(value->>'code'))) from jsonb_array_elements(p_positions))<>jsonb_array_length(p_positions) then raise exception 'Codici posizione duplicati o mancanti' using errcode='22023';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 perform 1 from public.teams where id=v_team for update;
 v_payload:=jsonb_build_object('name',trim(p_name),'description',nullif(trim(p_description),''),'positions',p_positions);
 select * into f from public.formations where create_request_id=p_request_id;
 if found then
  if f.team_id<>v_team or f.create_payload is distinct from v_payload then raise exception 'Richiesta già usata con contenuto diverso' using errcode='22023';end if;
  return f.id;
 end if;
 if exists(select 1 from public.formations where team_id=v_team and lower(trim(name))=lower(trim(p_name))) then raise exception 'Nome già usato nella società' using errcode='22023';end if;
 if (select count(*) from public.formations where team_id=v_team)>=200 then raise exception 'Massimo 200 moduli della società' using errcode='22023';end if;
 insert into public.formations(team_id,name,description,is_system,create_request_id,create_payload)
 values(v_team,trim(p_name),nullif(trim(p_description),''),false,p_request_id,v_payload) returning id into v_id;
 for slot in select value from jsonb_array_elements(p_positions) loop
  if jsonb_typeof(slot)<>'object' or coalesce(upper(trim(slot->>'code')),'')!~'^[A-Z0-9_]{2,15}$'
  or nullif(trim(slot->>'label'),'') is null or length(slot->>'label')>50 then raise exception 'Codice/etichetta posizione non validi' using errcode='22023';end if;
  if jsonb_typeof(slot->'x_percent') is distinct from 'number' or jsonb_typeof(slot->'y_percent') is distinct from 'number'
  or jsonb_typeof(slot->'is_goalkeeper') is distinct from 'boolean' then raise exception 'Coordinate/portiere non validi' using errcode='22023';end if;
  v_x:=(slot->>'x_percent')::numeric;v_y:=(slot->>'y_percent')::numeric;
  if v_x not between 0 and 100 or v_y not between 0 and 100 then raise exception 'Coordinate da 0 a 100' using errcode='22023';end if;
  if (slot->>'is_goalkeeper')::boolean then v_keepers:=v_keepers+1;end if;
  insert into public.formation_positions(formation_id,code,label,x_percent,y_percent,is_goalkeeper,sort_order)
  values(v_id,upper(trim(slot->>'code')),trim(slot->>'label'),round(v_x,2),round(v_y,2),(slot->>'is_goalkeeper')::boolean,v_order);
  v_order:=v_order+1;
 end loop;
 if v_keepers<>1 then raise exception 'Deve esserci esattamente una posizione portiere' using errcode='22023';end if;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.tactical_formations_list(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_items jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Moduli non autorizzati' using errcode='42501';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 select coalesce(jsonb_agg(jsonb_build_object('id',f.id,'name',f.name,'description',f.description,'is_system',f.is_system,
 'positions',coalesce((select jsonb_agg(jsonb_build_object('id',p.id,'code',p.code,'label',p.label,'x_percent',p.x_percent,'y_percent',p.y_percent,'is_goalkeeper',p.is_goalkeeper)
 order by p.sort_order,p.id) from public.formation_positions p where p.formation_id=f.id),'[]'::jsonb)) order by f.is_system desc,f.name,f.id),'[]'::jsonb)
 into v_items from public.formations f where f.team_id=v_team or (f.team_id is null and f.is_system);
 return jsonb_build_object('items',v_items,'can_create',app_private.roster_allowed(p_season_id,true));
end $function$;

CREATE OR REPLACE FUNCTION public.tactical_role_create(p_season_id uuid, p_name text, p_code text, p_group text, p_description text DEFAULT NULL::text, p_instructions jsonb DEFAULT '[]'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_id uuid;v_item jsonb;v_order integer:=0;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Creazione ruolo non autorizzata' using errcode='42501';end if;
 if nullif(trim(p_name),'') is null or length(trim(p_name))>80 then raise exception 'Nome obbligatorio, massimo 80 caratteri';end if;
 if p_code is null or upper(trim(p_code)) !~ '^[A-Z0-9_]{2,20}$' then raise exception 'Codice: da 2 a 20 lettere, numeri o underscore';end if;
 if p_group is null or p_group not in ('goalkeeper','defender','midfielder','forward') then raise exception 'Gruppo non valido';end if;
 if length(coalesce(p_description,''))>2000 then raise exception 'Descrizione troppo lunga';end if;
 if p_instructions is null or jsonb_typeof(p_instructions)<>'array' then raise exception 'Istruzioni non valide';end if;
 if jsonb_array_length(p_instructions)>20 then raise exception 'Massimo 20 istruzioni';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 perform 1 from public.teams where id=v_team for update;
 if (select count(*) from public.role_definitions where team_id=v_team)>=200 then raise exception 'Limite catalogo: 200 ruoli personalizzati';end if;
 if exists(select 1 from public.role_definitions where (team_id=v_team or (team_id is null and is_system)) and lower(code)=lower(trim(p_code))) then raise exception 'Codice già usato nel catalogo';end if;
 insert into public.role_definitions(team_id,name,code,position_group,description,is_system)
 values(v_team,trim(p_name),upper(trim(p_code)),p_group,nullif(trim(p_description),''),false) returning id into v_id;
 for v_item in select value from jsonb_array_elements(p_instructions) loop
  if jsonb_typeof(v_item)<>'object' or (v_item->>'phase') is null or (v_item->>'phase') not in ('possession','out_of_possession','transition','set_piece')
  or nullif(trim(v_item->>'instruction'),'') is null or length(v_item->>'instruction')>2000 then raise exception 'Istruzione non valida';end if;
  insert into public.role_instructions(role_id,phase,instruction,sort_order)
  values(v_id,v_item->>'phase',trim(v_item->>'instruction'),v_order);
  v_order:=v_order+1;
 end loop;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.tactical_roles_list(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_roles jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Catalogo non autorizzato' using errcode='42501';end if;
 select team_id into strict v_team from public.seasons where id=p_season_id;
 select coalesce(jsonb_agg(jsonb_build_object(
 'id',r.id,'name',r.name,'code',r.code,'position_group',r.position_group,
 'description',r.description,'is_system',r.is_system,
 'instructions',coalesce((select jsonb_agg(jsonb_build_object('phase',i.phase,'instruction',i.instruction) order by i.sort_order,i.id)
 from public.role_instructions i where i.role_id=r.id),'[]'::jsonb)
 ) order by r.position_group,r.name,r.id),'[]'::jsonb) into v_roles
 from public.role_definitions r where r.team_id=v_team or (r.team_id is null and r.is_system);
 return jsonb_build_object('can_create',app_private.roster_allowed(p_season_id,true),'roles',v_roles);
end $function$;

CREATE OR REPLACE FUNCTION public.training_attendance_finalize(p_training_id uuid, p_expected_revision bigint)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;issues text[];v_id uuid;v_count integer;
begin
 select * into t from public.trainings where id=p_training_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Chiusura non autorizzata' using errcode='42501';end if;
 if t.attendance_finalized_at is not null then
  if t.active_attendance_closure_id is not null then return t.active_attendance_closure_id;end if;
  raise exception 'Chiusura pregressa senza fotografia: serve verifica amministrativa' using errcode='22023';
 end if;
 if t.attendance_revision is distinct from p_expected_revision then raise exception 'Registro modificato. Ricarica' using errcode='PT409';end if;
 perform app_private.lock_attendance_identities(t.id);
 issues:=app_private.attendance_close_issues(t.id);
 if cardinality(issues)>0 then raise exception '%',array_to_string(issues,' ') using errcode='22023';end if;
 select count(*) into v_count from public.training_participants where training_id=t.id;
 insert into public.training_attendance_closures(training_id,source_revision,closed_by,participant_count)
 values(t.id,t.attendance_revision,auth.uid(),v_count) returning id into v_id;
 insert into public.training_attendance_closure_rows(closure_id,participant_id,season_player_id,player_id,status)
 select v_id,p.id,p.season_player_id,p.player_id,a.status
 from public.training_participants p join public.training_attendance a on a.participant_id=p.id and a.training_id=p.training_id and a.player_id=p.player_id
 where p.training_id=t.id;
 update public.trainings set attendance_finalized_at=now(),active_attendance_closure_id=v_id,attendance_revision=attendance_revision+1 where id=t.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_attendance_get(p_training_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;v_rows jsonb;v_expected bigint;v_issues text[];v_manage boolean;v_history jsonb;
begin
 select * into t from public.trainings where id=p_training_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,false) then raise exception 'Registro non autorizzato' using errcode='42501';end if;
 v_manage:=app_private.roster_allowed(t.season_id,true);
 select count(*) into v_expected from app_private.training_eligible_players(t.id);
 select coalesce(jsonb_agg(jsonb_build_object('participant_id',p.id,'player_id',p.player_id,'name',p.display_name_snapshot,
 'status',coalesce(a.status,'pending'),'reason',a.reason,'eligible',exists(select 1 from app_private.training_eligible_players(t.id) e
 where e.season_player_id=p.season_player_id and e.registration_id=p.registration_id)) order by p.display_name_snapshot,p.id),'[]'::jsonb)
 into v_rows from public.training_participants p left join public.training_attendance a on a.training_id=p.training_id and a.player_id=p.player_id where p.training_id=t.id;
 v_issues:=case when t.attendance_finalized_at is null then app_private.attendance_close_issues(t.id) else array[]::text[] end;
 select coalesce(jsonb_agg(to_jsonb(h) order by h.closed_at desc,h.id),'[]'::jsonb) into v_history from (
 select c.id,c.closed_at,c.reopened_at,c.reopen_reason,c.participant_count
 from public.training_attendance_closures c where c.training_id=t.id order by c.closed_at desc,c.id limit 5) h;
 return jsonb_build_object('initialized',t.attendance_initialized_at is not null,'revision',t.attendance_revision,
 'finalized',t.attendance_finalized_at is not null,'eligible_count',v_expected,'items',v_rows,
 'can_initialize',v_manage and t.session_status<>'cancelled' and t.attendance_finalized_at is null and t.attendance_initialized_at is null,
 'can_save',v_manage and t.session_status<>'cancelled' and t.attendance_finalized_at is null and t.attendance_initialized_at is not null
 and t.training_date+coalesce(t.start_time,time '00:00')<=now() at time zone 'Europe/Rome',
 'can_finalize',v_manage and t.attendance_finalized_at is null and cardinality(v_issues)=0,
 'can_reopen',v_manage and t.attendance_finalized_at is not null and t.active_attendance_closure_id is not null,
 'close_issues',to_jsonb(v_issues),'history',v_history);
end $function$;

CREATE OR REPLACE FUNCTION public.training_attendance_initialize(p_training_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;v_count bigint;
begin
 select * into t from public.trainings where id=p_training_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Operazione non autorizzata' using errcode='42501';end if;
 if t.session_status='cancelled' or t.attendance_finalized_at is not null then raise exception 'Registro non inizializzabile' using errcode='22023';end if;
 if t.attendance_initialized_at is not null then return;end if;
 perform app_private.lock_attendance_identities(t.id);
 if exists(select 1 from public.training_attendance a where a.training_id=t.id
 and not exists(select 1 from app_private.training_eligible_players(t.id) e where e.player_id=a.player_id)) then
 raise exception 'Presenze pregresse non compatibili con la rosa: serve verifica amministrativa' using errcode='22023';end if;
 select count(*) into v_count from app_private.training_eligible_players(t.id);
 if v_count=0 then raise exception 'Nessun giocatore previsto alla data della seduta. Verifica rosa e appartenenze' using errcode='22023';end if;
 if v_count>200 then raise exception 'Massimo 200 partecipanti in questa versione' using errcode='22023';end if;
 insert into public.training_participants(training_id,season_player_id,player_id,registration_id,display_name_snapshot)
 select t.id,e.season_player_id,e.player_id,e.registration_id,e.display_name from app_private.training_eligible_players(t.id) e;
 update public.training_attendance a set participant_id=p.id from public.training_participants p
 where a.training_id=t.id and p.training_id=t.id and a.player_id=p.player_id;
 update public.trainings set attendance_initialized_at=now(),attendance_revision=attendance_revision+1 where id=t.id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_attendance_reopen(p_training_id uuid, p_expected_revision bigint, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;
begin
 select * into t from public.trainings where id=p_training_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Riapertura non autorizzata' using errcode='42501';end if;
 if t.attendance_finalized_at is null then return;end if;
 if t.active_attendance_closure_id is null then raise exception 'Registro pregresso senza fotografia: revisione amministrativa necessaria' using errcode='22023';end if;
 if t.attendance_revision is distinct from p_expected_revision then raise exception 'Registro modificato. Ricarica' using errcode='PT409';end if;
 if nullif(trim(p_reason),'') is null or length(trim(p_reason))<10 or length(trim(p_reason))>500 then raise exception 'Motivazione richiesta: da 10 a 500 caratteri' using errcode='22023';end if;
 update public.training_attendance_closures set reopened_at=now(),reopened_by=auth.uid(),reopen_reason=trim(p_reason)
 where id=t.active_attendance_closure_id and training_id=t.id and reopened_at is null;
 if not found then raise exception 'Chiusura non coerente: verifica amministrativa necessaria';end if;
 update public.trainings set attendance_finalized_at=null,active_attendance_closure_id=null,attendance_revision=attendance_revision+1 where id=t.id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_attendance_save(p_training_id uuid, p_expected_revision bigint, p_entries jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;v_count bigint;v_entry jsonb;v_part public.training_participants%rowtype;v_status text;
begin
 select * into t from public.trainings where id=p_training_id for update;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,true) then raise exception 'Scrittura non autorizzata' using errcode='42501';end if;
 if t.attendance_initialized_at is null or t.attendance_finalized_at is not null or t.session_status='cancelled' then raise exception 'Registro non modificabile' using errcode='22023';end if;
 if (t.training_date+coalesce(t.start_time,time '00:00'))>now() at time zone 'Europe/Rome' then raise exception 'Non registrare presenze prima dell’inizio della seduta' using errcode='22023';end if;
 if t.attendance_revision is distinct from p_expected_revision then raise exception 'Registro modificato da un altro operatore. Ricarica' using errcode='PT409';end if;
 perform app_private.lock_attendance_identities(t.id);
 if exists(select 1 from public.training_participants p where p.training_id=t.id
 and not exists(select 1 from app_private.training_eligible_players(t.id) e where e.season_player_id=p.season_player_id and e.registration_id=p.registration_id)) then
 raise exception 'Un partecipante non è più compatibile con le appartenenze alla data seduta: serve riconciliazione autorizzata' using errcode='22023';end if;
 if p_entries is null or jsonb_typeof(p_entries)<>'array' then raise exception 'Registro non valido' using errcode='22023';end if;
 select count(*) into v_count from public.training_participants where training_id=t.id;
 if jsonb_array_length(p_entries)<>v_count or (select count(distinct x->>'participant_id') from jsonb_array_elements(p_entries) x)<>v_count then
 raise exception 'Inviare tutti i partecipanti una sola volta' using errcode='22023';end if;
 for v_entry in select value from jsonb_array_elements(p_entries) loop
  select * into v_part from public.training_participants where id=(v_entry->>'participant_id')::uuid and training_id=t.id;
  if not found then raise exception 'Partecipante non autorizzato' using errcode='42501';end if;
  v_status:=v_entry->>'status';
  if v_status is null or v_status not in ('pending','present','late','absent','excused','injured') then raise exception 'Stato presenza non valido' using errcode='22023';end if;
  if length(coalesce(v_entry->>'reason',''))>500 then raise exception 'Motivazione massimo 500 caratteri' using errcode='22023';end if;
  if v_status='pending' then
   if nullif(trim(v_entry->>'reason'),'') is not null then raise exception 'Scegli uno stato prima di salvare una motivazione' using errcode='22023';end if;
   delete from public.training_attendance where training_id=t.id and player_id=v_part.player_id;
  else
   insert into public.training_attendance(training_id,player_id,participant_id,status,reason,recorded_by)
   values(t.id,v_part.player_id,v_part.id,v_status,nullif(trim(v_entry->>'reason'),''),auth.uid())
   on conflict(training_id,player_id) do update set participant_id=excluded.participant_id,status=excluded.status,reason=excluded.reason,recorded_by=excluded.recorded_by;
  end if;
 end loop;
 update public.trainings set attendance_revision=attendance_revision+1 where id=t.id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_exercise_archive(p_training_id uuid, p_exercise_id uuid, p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;
begin
 t:=app_private.lock_training_exercises(p_training_id);
 if t.exercises_revision is distinct from p_expected_revision then raise exception 'Programma modificato: ricarica' using errcode='PT409';end if;
 update public.training_exercises set archived_at=now() where id=p_exercise_id and training_id=t.id and archived_at is null;
 if not found then raise exception 'Esercizio non disponibile' using errcode='42501';end if;
 update public.trainings set exercises_revision=exercises_revision+1 where id=t.id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_exercise_save(p_training_id uuid, p_exercise_id uuid, p_request_id uuid, p_expected_revision bigint, p_data jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;e public.training_exercises%rowtype;v_id uuid;v_duration integer;v_num integer;v_order integer;
begin
 t:=app_private.lock_training_exercises(p_training_id);
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Esercizio non valido' using errcode='22023';end if;
 -- Retry identico di una creazione: non duplica e non ripristina una riga archiviata.
 if p_exercise_id is null then
  if p_request_id is null then raise exception 'ID richiesta obbligatorio' using errcode='22023';end if;
  select * into e from public.training_exercises where create_request_id=p_request_id;
  if found then
   if e.training_id<>p_training_id or e.create_payload is distinct from p_data or e.archived_at is not null then raise exception 'Richiesta già utilizzata: ricarica la seduta' using errcode='22023';end if;
   return e.id;
  end if;
 end if;
 if t.exercises_revision is distinct from p_expected_revision then raise exception 'Programma modificato da un altro operatore. Ricarica gli esercizi' using errcode='PT409';end if;
 if nullif(trim(p_data->>'title'),'') is null or length(p_data->>'title')>120 then raise exception 'Titolo obbligatorio, massimo 120 caratteri' using errcode='22023';end if;
 if length(coalesce(p_data->>'description',''))>5000 or length(coalesce(p_data->>'purpose',''))>1000
 or length(coalesce(p_data->>'material',''))>1000 or length(coalesce(p_data->>'space_required',''))>500 then raise exception 'Testi troppo lunghi' using errcode='22023';end if;
 if coalesce(p_data->>'duration_minutes','')!~'^[0-9]{1,3}$' then raise exception 'Durata da 1 a 480 minuti' using errcode='22023';end if;
 v_duration:=(p_data->>'duration_minutes')::integer;
 if v_duration not between 1 and 480 then raise exception 'Durata da 1 a 480 minuti' using errcode='22023';end if;
 if nullif(p_data->>'num_players','') is not null then
  if (p_data->>'num_players')!~'^[0-9]{1,3}$' then raise exception 'Giocatori da 1 a 100' using errcode='22023';end if;
  v_num:=(p_data->>'num_players')::integer;
  if v_num not between 1 and 100 then raise exception 'Giocatori da 1 a 100' using errcode='22023';end if;
 end if;
 if p_exercise_id is null then
  if (select count(*) from public.training_exercises where training_id=t.id and archived_at is null)>=50 then raise exception 'Massimo 50 esercizi attivi per seduta' using errcode='22023';end if;
  select coalesce(max(sort_order),-1)+1 into v_order from public.training_exercises where training_id=t.id and archived_at is null;
  insert into public.training_exercises(training_id,title,description,purpose,num_players,duration_minutes,material,space_required,sort_order,create_request_id,create_payload)
  values(t.id,trim(p_data->>'title'),nullif(trim(p_data->>'description'),''),nullif(trim(p_data->>'purpose'),''),v_num,v_duration,
  nullif(trim(p_data->>'material'),''),nullif(trim(p_data->>'space_required'),''),v_order,p_request_id,p_data) returning id into v_id;
 else
  update public.training_exercises set title=trim(p_data->>'title'),description=nullif(trim(p_data->>'description'),''),purpose=nullif(trim(p_data->>'purpose'),''),
  num_players=v_num,duration_minutes=v_duration,material=nullif(trim(p_data->>'material'),''),space_required=nullif(trim(p_data->>'space_required'),'')
  where id=p_exercise_id and training_id=t.id and archived_at is null returning id into v_id;
  if v_id is null then raise exception 'Esercizio non disponibile' using errcode='42501';end if;
 end if;
 update public.trainings set exercises_revision=exercises_revision+1 where id=t.id;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_exercises_get(p_training_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;v_items jsonb;v_total bigint;v_window numeric;
begin
 select * into t from public.trainings where id=p_training_id for share;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,false) then raise exception 'Esercizi non disponibili' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',e.id,'title',e.title,'description',e.description,
 'purpose',e.purpose,'num_players',e.num_players,'duration_minutes',e.duration_minutes,
 'material',e.material,'space_required',e.space_required,'sort_order',e.sort_order) order by e.sort_order,e.id),'[]'::jsonb),
 coalesce(sum(e.duration_minutes),0) into v_items,v_total from public.training_exercises e where e.training_id=t.id and e.archived_at is null;
 if t.start_time is not null and t.end_time is not null then v_window:=extract(epoch from(t.end_time-t.start_time))/60;end if;
 return jsonb_build_object('items',v_items,'revision',t.exercises_revision,'total_minutes',v_total,'window_minutes',v_window,
 'can_manage',app_private.roster_allowed(t.season_id,true) and t.session_status='scheduled' and t.attendance_finalized_at is null);
end $function$;

CREATE OR REPLACE FUNCTION public.training_exercises_reorder(p_training_id uuid, p_ids uuid[], p_expected_revision bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;v_count bigint;
begin
 t:=app_private.lock_training_exercises(p_training_id);
 if t.exercises_revision is distinct from p_expected_revision then raise exception 'Programma modificato: ricarica' using errcode='PT409';end if;
 select count(*) into v_count from public.training_exercises where training_id=t.id and archived_at is null;
 if p_ids is null or cardinality(p_ids)<>v_count or (select count(distinct id) from unnest(p_ids) x(id))<>v_count
 or exists(select 1 from unnest(p_ids) x(id) where not exists(select 1 from public.training_exercises e where e.id=x.id and e.training_id=t.id and e.archived_at is null)) then
 raise exception 'Ordine incompleto o non valido' using errcode='22023';end if;
 update public.training_exercises e set sort_order=(x.ord-1)::integer from unnest(p_ids) with ordinality x(id,ord)
 where e.id=x.id and e.training_id=t.id;
 update public.trainings set exercises_revision=exercises_revision+1 where id=t.id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_session_get(p_training_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.trainings%rowtype;
begin
 select * into t from public.trainings where id=p_training_id;
 if not found or auth.uid() is null or not app_private.roster_allowed(t.season_id,false) then raise exception 'Seduta non disponibile' using errcode='42501';end if;
 if not exists(select 1 from public.seasons s where s.id=t.season_id and s.team_id=t.team_id) then raise exception 'Società incoerente';end if;
 return jsonb_build_object('item',to_jsonb(t)-'create_payload'-'create_request_id',
 'can_manage',app_private.roster_allowed(t.season_id,true) and t.attendance_finalized_at is null);
end $function$;

CREATE OR REPLACE FUNCTION public.training_session_save(p_season_id uuid, p_training_id uuid, p_request_id uuid, p_expected_updated_at timestamp with time zone, p_title text, p_date date, p_start time without time zone, p_end time without time zone, p_location text, p_objective text, p_notes text, p_status text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_team uuid;v_id uuid;t public.trainings%rowtype;v_payload jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,true) then raise exception 'Scrittura non autorizzata' using errcode='42501';end if;
 if nullif(trim(p_title),'') is null or length(trim(p_title))>120 then raise exception 'Titolo obbligatorio, massimo 120 caratteri' using errcode='22023';end if;
 if length(coalesce(p_location,''))>250 or length(coalesce(p_objective,''))>2000 or length(coalesce(p_notes,''))>5000 then raise exception 'Testi troppo lunghi' using errcode='22023';end if;
 perform app_private.validate_training_session(p_season_id,p_date,p_start,p_end,p_status);
 select team_id into strict v_team from public.seasons where id=p_season_id;
 v_payload:=jsonb_build_object('season',p_season_id,'title',trim(p_title),'date',p_date,'start',p_start,'end',p_end,
 'location',nullif(trim(p_location),''),'objective',nullif(trim(p_objective),''),'notes',nullif(trim(p_notes),''),'status',p_status);
 if p_training_id is null then
  if p_request_id is null then raise exception 'Identificativo richiesta obbligatorio';end if;
  perform pg_advisory_xact_lock(hashtextextended(p_request_id::text,0));
  select * into t from public.trainings where create_request_id=p_request_id;
  if found then
   if t.created_by is distinct from auth.uid() or t.season_id<>p_season_id or t.create_payload is distinct from v_payload then
    raise exception 'Richiesta già usata con contenuto diverso. Ricaricare elenco prima di riprovare' using errcode='22023';
   end if;
   return t.id;
  end if;
  insert into public.trainings(team_id,season_id,title,training_date,start_time,end_time,location,objective,notes,session_status,created_by,create_request_id,create_payload)
  values(v_team,p_season_id,trim(p_title),p_date,p_start,p_end,nullif(trim(p_location),''),nullif(trim(p_objective),''),nullif(trim(p_notes),''),p_status,auth.uid(),p_request_id,v_payload)
  returning id into v_id;
 else
  select * into t from public.trainings where id=p_training_id for update;
  if not found or t.season_id<>p_season_id or t.team_id<>v_team then raise exception 'Seduta non disponibile' using errcode='42501';end if;
  if t.attendance_finalized_at is not null then raise exception 'Registro chiuso: prima occorre una riapertura autorizzata' using errcode='22023';end if;
  if t.updated_at is distinct from p_expected_updated_at then raise exception 'Seduta modificata da un altro operatore. Riapri il dettaglio' using errcode='PT409';end if;
  update public.trainings set title=trim(p_title),training_date=p_date,start_time=p_start,end_time=p_end,
  location=nullif(trim(p_location),''),objective=nullif(trim(p_objective),''),notes=nullif(trim(p_notes),''),session_status=p_status
  where id=t.id returning id into v_id;
 end if;
 return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.training_sessions_list(p_season_id uuid, p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
 if auth.uid() is null or not app_private.roster_allowed(p_season_id,false) then raise exception 'Allenamenti non autorizzati' using errcode='42501';end if;
 if p_from is null or p_to is null or p_to<p_from or p_to-p_from>366 then raise exception 'Periodo non valido: massimo 367 giorni inclusi' using errcode='22023';end if;
 with limited as (
 select t.* from public.trainings t join public.seasons s on s.id=t.season_id and s.team_id=t.team_id
 where t.season_id=p_season_id and t.training_date between p_from and p_to
 order by t.training_date desc,t.start_time desc nulls last,t.id limit 201
 ), numbered as (select l.*,row_number() over(order by l.training_date desc,l.start_time desc nulls last,l.id) n from limited l)
 select jsonb_build_object('can_manage',app_private.roster_allowed(p_season_id,true),
 'has_more',count(*)>200,'items',coalesce(jsonb_agg(to_jsonb(numbered)-'n'-'create_payload'-'create_request_id'
 order by training_date desc,start_time desc nulls last,id) filter(where n<=200),'[]'::jsonb)) into result from numbered;
 return result;
end $function$;
