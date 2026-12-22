-- ===========================================================================
-- Clubes Seed Data — NERDC 2025 Corrected Curriculum Topics + Kids Tracks +
--                    Company Tracks + Sample Flagship Clubs
--
-- Idempotent: safe to re-run via `supabase db reset` or `psql -f seed.sql`.
-- ===========================================================================

-- ----------------------------------------- NERDC 2025 Curriculum Topics
-- Codes match lib/data/curriculum.dart verbatim (MTH not MAT; CHS, DGT,
-- CHM, and individual TRD-* trades — never generic TRD).
insert into public.curriculum_topics
  (subject_code, subject_name, field, class_level, term, week, code, title, detail)
values
  -- Physics SS2 Term 2
  ('PHY', 'Physics', 'science', 'SS2', 2, 1, 'PHY-SS2-T2-W1', 'Simple machines',
   'Levers, pulleys, inclined plane, screw, wheel and axle, gears'),
  ('PHY', 'Physics', 'science', 'SS2', 2, 2, 'PHY-SS2-T2-W2', 'Work, energy and power',
   'Relationship between work, energy and power'),
  ('PHY', 'Physics', 'science', 'SS2', 2, 3, 'PHY-SS2-T2-W3', 'Electricity',
   'Current, voltage, conductors and insulators'),
  ('PHY', 'Physics', 'science', 'SS2', 2, 4, 'PHY-SS2-T2-W4', 'Electric circuits',
   'Simple circuits; series and parallel connections'),
  ('PHY', 'Physics', 'science', 'SS2', 2, 5, 'PHY-SS2-T2-W5', 'Magnetism',
   'Electromagnets; uses in daily life'),

  -- English Language SS1 Term 1
  ('ENG', 'English Language', 'core', 'SS1', 1, 1, 'ENG-SS1-T1-W1', 'Comprehension — main ideas',
   'Identifying topic sentences, main ideas and supporting details'),
  ('ENG', 'English Language', 'core', 'SS1', 1, 2, 'ENG-SS1-T1-W2', 'Vocabulary — synonyms and antonyms',
   'Contextual meaning, register and word choice'),
  ('ENG', 'English Language', 'core', 'SS1', 1, 3, 'ENG-SS1-T1-W3', 'Concord (subject-verb agreement)',
   'Grammatical agreement across singular, plural and compound subjects'),
  ('ENG', 'English Language', 'core', 'SS1', 1, 4, 'ENG-SS1-T1-W4', 'Essay writing — narrative',
   'Planning, paragraphing and vivid storytelling'),
  ('ENG', 'English Language', 'core', 'SS1', 1, 7, 'ENG-SS1-T1-W7', 'Summary writing skills',
   'Distilling key points in clear, concise sentences'),
  ('ENG', 'English Language', 'core', 'SS1', 1, 8, 'ENG-SS1-T1-W8', 'Speech sounds — vowels and consonants',
   'Pure vowels, diphthongs and consonant contrasts'),

  -- General Mathematics SS1 Term 1 (MTH, stable across JSS and SS)
  ('MTH', 'General Mathematics', 'core', 'SS1', 1, 1, 'MTH-SS1-T1-W1', 'Number bases',
   'Converting between base 10, base 2 and other bases; binary arithmetic'),
  ('MTH', 'General Mathematics', 'core', 'SS1', 1, 2, 'MTH-SS1-T1-W2', 'Algebraic expressions',
   'Simplification, expansion, factorisation and substitution'),
  ('MTH', 'General Mathematics', 'core', 'SS1', 1, 7, 'MTH-SS1-T1-W7', 'Geometry — lines, angles, triangles',
   'Angle properties of parallel lines, triangles and polygons'),
  ('MTH', 'General Mathematics', 'core', 'SS1', 1, 9, 'MTH-SS1-T1-W9', 'Introduction to trigonometry',
   'Sine, cosine and tangent ratios in right-angled triangles'),

  -- Additional NERDC 2025 Core & Trade samples
  ('CHS', 'Citizenship and Heritage Studies', 'core', 'SS1', 1, 1, 'CHS-SS1-T1-W1', 'Nigerian civic values and constitutional duties',
   'Rights, duties and community stewardship'),
  ('DGT', 'Digital Technologies', 'core', 'SS1', 1, 1, 'DGT-SS1-T1-W1', 'Computational thinking and algorithms',
   'Decomposition, flowcharts and step-by-step problem solving'),
  ('CHM', 'Chemistry', 'science', 'SS1', 1, 1, 'CHM-SS1-T1-W1', 'Particulate nature of matter',
   'Atoms, molecules, ions and physical vs chemical changes'),
  ('TRD-SPV', 'Solar Photovoltaic Installation and Maintenance', 'trade', 'SS1', 1, 1, 'TRD-SPV-SS1-T1-W1', 'Solar cell basics and panel sizing',
   'PV cells, charge controllers, inverters and safe DC wiring'),
  ('TRD-CHR', 'Computer Hardware and GSM Repairs', 'trade', 'SS1', 1, 1, 'TRD-CHR-SS1-T1-W1', 'Diagnostic safety and motherboard components',
   'ESD precautions, multimeter testing and power-rail tracing')
on conflict (code) do nothing;

-- ----------------------------------------- Global Kids Mode Foundation Tracks
insert into public.kids_school_tracks
  (id, school_id, title, summary, age_range, tone, tts_default, sequence)
values
  ('10000000-0000-4000-8000-000000000001', null, 'Little Builders',
   'Build simple levers, bridges and everyday machines step by step.', '6-12', 'sun', true, 1),
  ('10000000-0000-4000-8000-000000000002', null, 'Body Explorers',
   'Discover how your heart, lungs and senses keep you moving.', '6-12', 'pink', true, 2),
  ('10000000-0000-4000-8000-000000000003', null, 'Sky Starters',
   'Explore paper gliders, rockets and why airplanes stay in the air.', '6-12', 'blue', true, 3),
  ('10000000-0000-4000-8000-000000000004', null, 'Robot Friends',
   'Give clear step-by-step commands and solve fun pattern puzzles.', '6-12', 'mint', true, 4)
on conflict (id) do nothing;

-- ----------------------------------------- Sample Company Tracks (16+ Career Hub)
insert into public.company_tracks
  (id, company_name, title, summary, skills, duration_weeks, openings, sponsored, remote, min_age)
values
  ('20000000-0000-4000-8000-000000000001', 'Lagos MedTech Labs', 'Biomedical Engineering Sprint',
   'Build a mentor-verified vital-signs monitor prototype and clinical safety logbook.',
   array['Sensors', 'Signal Filtering', 'Biomedical Safety'], 8, 12, true, true, 16),
  ('20000000-0000-4000-8000-000000000002', 'NaijaGrid Robotics', 'Mechatronics & Solar Automation',
   'Wire circuits, test motor torque, and automate off-grid solar trackers.',
   array['Circuits', 'Microcontrollers', 'Solar PV'], 8, 15, true, true, 16),
  ('20000000-0000-4000-8000-000000000003', 'Savannah Aero Works', 'Aerospace Flight Dynamics Lab',
   'Model projectile lift, drag, and glider stability for regional drone delivery.',
   array['Aerodynamics', 'Physics', 'Simulation'], 6, 8, true, true, 16),
  ('20000000-0000-4000-8000-000000000004', 'Kano AI Studio', 'Applied AI Engineering Track',
   'Design grounded datasets, evaluate model accuracy, and ship low-data tools.',
   array['Python', 'Evaluation', 'Prompt Engineering'], 8, 20, true, true, 16)
on conflict (id) do nothing;

-- ----------------------------------------- Optional Sample Flagship Clubs
-- Only seeds sample clubs if at least one mentor profile already exists in
-- auth.users / public.profiles (so `supabase db reset` never fails on empty auth).
do $$
declare
  sample_mentor uuid;
begin
  select id into sample_mentor
  from public.profiles
  where role = 'mentor'
  order by created_at asc
  limit 1;

  if sample_mentor is not null then
    insert into public.clubs
      (id, mentor_id, title, focus, category, level, tone, weeks, weekly_minutes,
       max_members, is_paid, price_naira, requirements, tags, status)
    values
      ('30000000-0000-4000-8000-000000000001', sample_mentor,
       'SS2 Physics & Circuits Lab',
       'Master NERDC SS2 electricity, simple machines and WAEC practicals through guided labs.',
       'Science', 'Intermediate', 'blue', 12, 90, 40, false, 0,
       array['Exercise book', 'Scientific calculator'],
       array['PHY', 'WAEC', 'Circuits', 'SS2'], 'open'),
      ('30000000-0000-4000-8000-000000000002', sample_mentor,
       'Mechatronics Builders Club',
       'Design real robots, gears and sensors from classroom notes to working prototypes.',
       'Mechatronics', 'Beginner', 'blue', 8, 75, 30, false, 0,
       array['Curiosity', 'Notebook'],
       array['Mechatronics', 'Robotics', 'DGT'], 'open'),
      ('30000000-0000-4000-8000-000000000003', sample_mentor,
       'Biomedical Engineering Explorers',
       'See how engineering solves Nigerian healthcare challenges from prosthetics to diagnostics.',
       'Biomedical Engineering', 'Beginner', 'pink', 8, 60, 25, false, 0,
       array['Biology basics'],
       array['Biomedical', 'BIO', 'Health'], 'open'),
      ('30000000-0000-4000-8000-000000000004', sample_mentor,
       'AI Engineering Studio',
       'Understand how smart systems learn, test them fairly, and build helpful school tools.',
       'AI Engineering', 'Intermediate', 'mint', 8, 75, 30, true, 3500,
       array['Basic algebra (MTH)'],
       array['AI', 'DGT', 'Python'], 'open')
    on conflict (id) do nothing;
  end if;
end $$;
