# SEWAA / ACRIFI cGAN workshop, Day 2: data quality control, preprocessing, normalization and missing data

Session deck for Tuesday 1 December 2026, 10:30–13:00, Onomo Hotel, Kigali
(METEO RWANDA with ICPAC).

- `Joel_Nyongesa_SEWAA_Day2_Data_QC_Preprocessing.pptx` is the editable deck, written in plain language for forecasters: 27 main slides plus 4 backup slides (training sample, scaling-file rules, a starter Python check script), with a speaker talk track in the notes of every slide.
- `Joel_Nyongesa_SEWAA_Day2_Data_QC_Preprocessing.pdf` is a backup copy of the slides for presenting.
- `Joel_Nyongesa_SEWAA_Day2_Speaker_Notes.pdf` is the printable speaker script: each slide with its timing, key point, what to say, questions for the room, likely questions and answers, and the link to the next slide.
- `source/build.js` regenerates the slides (pptxgenjs), `source/rwanda_elev.py` draws the Rwanda elevation map, `source/speaker_notes.py` holds the script, `source/apply_notes.py` writes it into the deck's notes, and `source/make_handout.py` builds the printable notes.

Every cGAN-specific fact in the deck comes from the SEWAA-forecasts code:
`24h_accumulations/cGAN/dsrnngan/data.py`, `forecast_date.py`, `forecast_date_MW.py`,
`tfrecords_generator.py`, `config.yaml`, `run_forecast.py`, `dataset_config.py`, and the
normalization constants in `datasets/imerg/24h/FCSTNorm2018.pkl`. The map uses
`datasets/shared/elev.nc` and `shapes/Rwanda_shapes/`.
