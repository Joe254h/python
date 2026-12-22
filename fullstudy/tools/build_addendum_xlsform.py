import json, sys
from openpyxl import Workbook
from openpyxl.styles import Font, Alignment, PatternFill

FORM = json.load(open('data/form_content.json'))
def L1(x):
    if isinstance(x, list): return x[0] if x else ''
    return x if x else ''
QT = {it['name']: L1(it.get('label')) for it in FORM['survey'] if it.get('name') and it.get('label')}
LISTS = {}
for r in FORM['choices']:
    LISTS.setdefault(r['list_name'], []).append((str(r['name']), L1(r.get('label'))))

def qt(v, fallback=''):
    return QT.get(v, fallback or f'[{v}]').strip()

wb = Workbook()
# ---------------- survey sheet ----------------
sv = wb.active; sv.title = 'survey'
COLS = ['type','name','label','hint','required','relevant','appearance','constraint',
        'constraint_message','calculation','repeat_count','read_only']
sv.append(COLS)
def row(**kw):
    sv.append([kw.get(c,'') for c in COLS])

def note(name, label): row(type='note', name=name, label=label)
def grp(name, label): row(type='begin_group', name=name, label=label)
def endgrp(): row(type='end_group')

row(type='start', name='start_time'); row(type='end', name='end_time')
row(type='today', name='survey_date'); row(type='deviceid', name='device_id')

# --- A. interview record
grp('sec_a','Section A. Interview record')
row(type='select_one enum_list', name='a1_enumerator', label='A1. Enumerator',
    required='yes', appearance='minimal')
row(type='date', name='a2_date', label='A2. Date of interview', required='yes')
row(type='select_one market_list', name='a3_market', label='A3. Market',
    required='yes', appearance='minimal')
row(type='select_one recruit_route', name='a4_route',
    label='A4. How was this respondent reached?', required='yes')
row(type='text', name='a5_main_survey_id',
    label='A5. If re-approached from the main survey, respondent ID',
    relevant="${a4_route} = '5'")
row(type='select_multiple comm_format', name='a6_comm_format',
    label='A6. Communication format used for consent and this interview', required='yes')
row(type='text', name='a6_comm_other', label='A6 Other: which format?',
    relevant="selected(${a6_comm_format}, '7')")
row(type='select_one interpreter', name='a7_interpreter', label='A7. Interpreter present',
    required='yes')
note('a8_consent_note', 'A8. CONSENT. Read the information sheet in the format recorded at A6. '
     'Confirm the respondent understands that this covers information about their child as well '
     'as themselves, that no child name is recorded, and that they may stop at any point.')
row(type='select_one yes_no', name='a9_consent', label='A9. Consent given to proceed?',
    required='yes')
endgrp()

# --- B. who is being described
grp('sec_b','Section B. Who is being described')
row(type='select_one yes_no_pns', name='b1_resp_disability',
    label='B1. Does the respondent have a disability, a diagnosed condition, or difficulty in '
          'any of the Washington Group domains? (self-identified, no proof required)',
    required='yes', relevant="${a9_consent} = '1'")
row(type='integer', name='b2_n_children_concern',
    label='B2. How many children aged 0 to 8 in the respondent\u2019s care have a disability, a '
          'diagnosed condition, or a developmental concern?',
    required='yes', constraint='. >= 0 and . <= 10',
    constraint_message='Enter a number between 0 and 10.', relevant="${a9_consent} = '1'")
endgrp()

# --- C. respondent access
grp('sec_c','Section C. The respondent\u2019s own access')
REL_C = "${b1_resp_disability} = '1'"
row(type='text', name='c1_commute', label='C1. ' + qt('h1_commute_difficulties')[4:].strip(), relevant=REL_C)
row(type='text', name='c2_mobility', label='C2. ' + qt('h2_market_mobility_difficulties')[4:].strip(), relevant=REL_C)
row(type='text', name='c3_dropoff', label='C3. ' + qt('h3_dropoff_collection_needs')[4:].strip(),
    hint='Probe until the answer names something concrete.', relevant=REL_C)
row(type='select_one yes_no_dk_ref', name='c4_refused',
    label='C4. ' + qt('h4_refused_service_disability')[4:].strip(), relevant=REL_C)
row(type='text', name='c5_refusal_details', label='C5. Can you tell me a little about that?',
    relevant="${c4_refused} = '1'")
row(type='select_multiple comm_format', name='c6_comm_pref',
    label='C6. ' + qt('h5_comm_format_pref')[4:].strip(), relevant=REL_C)
endgrp()

# --- D/F per child, as a repeat
row(type='begin_repeat', name='child_block', label='Child details',
    repeat_count='if(${b2_n_children_concern} > 2, 2, ${b2_n_children_concern})')
row(type='integer', name='b3_age_years', label='B3a. Child\u2019s age, completed years',
    required='yes', constraint='. >= 0 and . <= 8',
    constraint_message='This addendum covers children aged 0 to 8.')
row(type='integer', name='b3_age_months', label='B3b. Additional completed months',
    constraint='. >= 0 and . <= 11', constraint_message='Enter 0 to 11.')
row(type='select_one child_sex', name='b4_child_sex', label='B4. Child\u2019s sex', required='yes')
row(type='select_one roster_match', name='b5_in_roster',
    label='B5. Is this child in the respondent\u2019s main survey roster?')

grp('sec_d','Section D. This child\u2019s needs')
row(type='select_one yes_no_dk_ref', name='d1_refused_child',
    label='D1. ' + qt('h6_childcare_refused_child')[4:].strip())
row(type='text', name='d2_refusal_reason', label='D2. What reason were you given?',
    relevant="${d1_refused_child} = '1'")
row(type='select_multiple disability_provisions', name='d3_space_features',
    label='D3. ' + qt('h8_space_features_needed')[4:].strip(),
    hint='This is the design specification for the centre. Probe until concrete.', required='yes')
row(type='text', name='d3_other', label='D3 Other: what else is needed?',
    relevant="selected(${d3_space_features}, '7')")
row(type='select_one yes_no_dk_ref', name='d4_therapy',
    label='D4. ' + qt('h9_therapy_service_received')[4:].strip())
row(type='text', name='d5_therapy_list', label='D5. Which therapy, assessment or support service?',
    relevant="${d4_therapy} = '1'")
row(type='select_multiple child_care_support', name='d6_daily_support',
    label='D6. ' + qt('h10_daily_caregiver_support')[4:].strip(),
    hint='Drives the staffing and training specification.', required='yes')
row(type='text', name='d6_other', label='D6 Other: what other support?',
    relevant="selected(${d6_daily_support}, '10')")
row(type='text', name='d7_training_needed',
    label='D7. ' + qt('h11_caregiver_training_needed')[4:].strip())
row(type='select_one inclusion_arrangement', name='d8_arrangement',
    label='D8. ' + qt('h12_inclusion_arrangement')[4:].strip())
row(type='text', name='d8_other', label='D8 Other: what arrangement?',
    relevant="${d8_arrangement} = '4'")
row(type='text', name='d9_why_best', label='D9. ' + qt('h13_why_arrangement_best')[4:].strip())
endgrp()

REL_F = "${b3_age_years} < 2"
grp('sec_f','Section F. Children under 2')
row(type='note', name='f0_note', relevant=REL_F,
    label='These questions record what you observe and what services the child is in contact '
          'with. They are NOT a disability screen and must not be reported as prevalence.')
row(type='select_one yes_no_dk', name='f1_preterm',
    label='F1. Was the child born early, or did they spend time in a newborn unit after birth?',
    relevant=REL_F)
row(type='select_one yes_no_dk_ref', name='f2_clinician_concern',
    label='F2. Has a health worker ever told you they have a concern about how this child is '
          'growing, moving, hearing, seeing or responding?', relevant=REL_F)
row(type='select_one yes_no_notsure', name='f3_caregiver_concern',
    label='F3. Do you yourself have any concern about how this child is developing?',
    relevant=REL_F)
row(type='text', name='f4_concern_detail', label='F4. What is the concern?',
    relevant="${f2_clinician_concern} = '1' or ${f3_caregiver_concern} = '1'")
row(type='select_one yes_no_dk_ref', name='f5_regular_appointments',
    label='F5. Does this child attend any clinic, therapy or follow-up appointment on a regular '
          'basis?', relevant=REL_F)
row(type='text', name='f6_appointment_pattern', label='F6. How often, and on which days?',
    hint='Appointment patterns decide whether a childcare place can be held open.',
    relevant="${f5_regular_appointments} = '1'")
row(type='select_multiple child_care_support', name='f7_daily_support',
    label='F7. During a normal day, what does this child need that an ordinary caregiver might '
          'not provide?', relevant=REL_F)
row(type='select_multiple disability_provisions', name='f8_space_features',
    label='F8. What would a childcare space need to have before you would leave this child there?',
    relevant=REL_F)
row(type='text', name='f9_unsuitable',
    label='F9. Is there anything about this child\u2019s care that would make a childcare space '
          'unsuitable, whatever it provided?', relevant=REL_F)
endgrp()
row(type='end_repeat')

# --- E. barriers
grp('sec_e','Section E. Barriers and inclusion requirements')
row(type='select_multiple inclusion_barriers', name='e1_barriers',
    label='E1. ' + qt('h14_childcare_barriers')[5:].strip(), required='yes')
row(type='text', name='e1_other', label='E1 Other: what else made it difficult?',
    relevant="selected(${e1_barriers}, '9')")
row(type='select_one inclusion_barriers', name='e2_main_barrier',
    label='E2. Which of these is the single main barrier?',
    relevant="count-selected(${e1_barriers}) >= 1 and not(selected(${e1_barriers}, '8'))")
row(type='select_one mandatory_inclusion', name='e3_mandatory',
    label='E3. ' + qt('h15_mandatory_inclusion')[5:].strip(), required='yes')
row(type='text', name='e4_mandatory_reason', label='E4. What is the main reason for your answer?')
row(type='select_one ncpwd_reg', name='e5_ncpwd',
    label='E5. Are you, or is your child, registered with the National Council for Persons with '
          'Disabilities?')
row(type='select_one yes_no_dk', name='e6_tried_register', label='E6. Have you ever tried to register?',
    relevant="${e5_ncpwd} = '4' or ${e5_ncpwd} = '5'")
row(type='text', name='e7_register_details', label='E7. What happened, or why not?',
    relevant="${e6_tried_register} = '1'")
row(type='select_one backup_caregiver', name='e8_backup',
    label='E8. ' + qt('h18_backup_pickup_person')[4:].strip())
row(type='text', name='e8_other', label='E8 Other: who would do it?',
    relevant="${e8_backup} = '6'")
endgrp()

# --- G. close
grp('sec_g','Section G. Close')
row(type='select_multiple others_present', name='g1_others_present',
    label='G1. Was anyone else present during the interview?')
row(type='select_one yes_no_dk', name='g2_presence_affected',
    label='G2. Did their presence appear to affect the answers?',
    relevant="count-selected(${g1_others_present}) >= 1 and not(selected(${g1_others_present}, '1'))")
row(type='select_one yes_no', name='g3_fgd_consent',
    label='G3. Does the respondent consent to being contacted about the focus group with '
          'caregivers of children with disabilities?')
row(type='select_one safeguard_action', name='g4_safeguarding',
    label='G4. Did anything in this interview require a safeguarding referral?', required='yes')
row(type='text', name='g5_enumerator_notes',
    label='G5. Enumerator notes (do not record any child\u2019s name)')
endgrp()

# ---------------- choices sheet ----------------
ch = wb.create_sheet('choices')
ch.append(['list_name','name','label'])
def put(list_name, pairs):
    for code, lab in pairs:
        ch.append([list_name, code, lab])

# reused verbatim from the deployed form
for ln in ['comm_format','disability_provisions','child_care_support','inclusion_arrangement',
           'inclusion_barriers','backup_caregiver','mandatory_inclusion','ncpwd_reg',
           'yes_no','yes_no_dk','yes_no_dk_ref','child_sex','others_present']:
    put(ln, LISTS[ln])

put('recruit_route', [('1','NCPWD county office'),('2','Disability organisation'),
                      ('3','Market committee or market master'),
                      ('4','Referral from another participant'),
                      ('5','Re-approached from the main survey')])
put('interpreter', [('1','No interpreter'),('2','Kenyan Sign Language'),
                    ('3','Other language'),('4','Other')])
put('yes_no_pns', [('1','Yes'),('2','No'),('3','Prefers not to say')])
put('yes_no_notsure', [('1','Yes'),('2','No'),('3','Not sure')])
put('roster_match', [('1','Yes'),('2','No'),('3','Not applicable, not in the main survey')])
put('safeguard_action', [('1','No'),('2','Yes, referred the same day'),
                         ('3','Yes, referral pending')])
# Enumerators and markets as dropdowns, which the main survey collected as free text.
put('enum_list', [(str(i+1), n) for i, n in enumerate(
    ['Enumerator 1','Enumerator 2','Enumerator 3','Enumerator 4','Enumerator 5','Other'])])
put('market_list', [(str(i+1), n) for i, n in enumerate(
    ['64-Iconic (Champions Retail)','Main Municipal','Kahoya','Kimumu-Bahati','West','Marura',
     'Kapseret','Kesses','Cheptiret','Langas','Annex/Rehema','Kapsoya','Kipkaren','Gikomba',
     'Other'])])

# ---------------- settings sheet ----------------
st = wb.create_sheet('settings')
st.append(['form_title','form_id','version','default_language'])
st.append(['Childcare Addendum: Section H purposive sample',
           'childcare_addendum_section_h', '2026122201', 'English (en)'])

# formatting
for sh in (sv, ch, st):
    for c in sh[1]:
        c.font = Font(bold=True)
        c.fill = PatternFill('solid', fgColor='DDDDDD')
    sh.freeze_panes = 'A2'
for col, w in zip('ABCDEFGHIJKL', [26,24,70,34,10,40,14,22,26,18,20,10]):
    sv.column_dimensions[col].width = w
for col, w in zip('ABC', [24,8,60]): ch.column_dimensions[col].width = w
for col, w in zip('ABCD', [44,32,14,18]): st.column_dimensions[col].width = w
for sh in (sv, ch):
    for r in sh.iter_rows(min_row=2):
        for c in r: c.alignment = Alignment(vertical='top', wrap_text=True)

out = 'out/Addendum_Section_H_KoboForm.xlsx'
wb.save(out)
print(f'Written: {out}')
print(f'  survey rows : {sv.max_row - 1}')
print(f'  choice rows : {ch.max_row - 1}')
print(f'  choice lists: {len(set(r[0].value for r in ch.iter_rows(min_row=2)))}')
