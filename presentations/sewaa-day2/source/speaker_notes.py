"""Speaker notes for the SEWAA Day 2 deck, keyed by slide title.

Each entry: time, key, say (list of short spoken paragraphs), ask (list), qa (list of (question, answer)), next.
Used by apply_notes.py (PowerPoint notes) and make_handout.py (printable PDF).
"""

NOTES = {
"Data quality control, preprocessing, normalization and handling missing data": dict(
    time="10:30 · 1 min",
    key="The cGAN can only be as good as the data we give it.",
    say=[
        "Good morning, everyone. I'm Joel Nyongesa, from ICPAC. Thank you to Meteo Rwanda for hosting us.",
        "This morning we looked at which forecast and observation data we have. In this session we look at how to make that data trustworthy before the cGAN uses it.",
        "If you remember one thing from today, let it be this: the model can only be as good as the data we give it.",
    ],
    ask=[],
    qa=[],
    next="Here is how we will spend the next two and a half hours.",
),

"Today's session at a glance": dict(
    time="10:31 · 2 min",
    key="Five short topics, then hands-on practice.",
    say=[
        "We have five short topics. Why good data matters. How to check data quality. How we prepare the data. How we put all the data on one scale. And what to do when data is missing.",
        "At 12:25 we stop talking and you try it yourselves, in pairs.",
        "By the end, you should be able to spot bad data, explain how data is prepared for the cGAN, and decide what to do with gaps.",
        "Please stop me at any time. You know your stations far better than any model does.",
    ],
    ask=[],
    qa=[],
    next="First: why does data quality matter so much for a model like the cGAN?",
),

"The cGAN learns from the data we give it": dict(
    time="10:33 · 3 min",
    key="Wrong data teaches the model the wrong lesson, and it repeats that lesson in every forecast.",
    say=[
        "The cGAN is a machine-learning model. It looked at many past IFS forecasts side by side with the rain that really fell, and learned how the two are related.",
        "It is like a student learning from a textbook. If the textbook has wrong answers, the student learns the wrong answers, and repeats them with confidence.",
        "For each forecast, the model reads 26 input maps and 2 fixed maps, and it produces 1,000 possible rain maps. So one broken input map does not spoil one rain map. It spoils all 1,000.",
        "And when we check the model this week, the check is only fair if the observations are right.",
    ],
    ask=[],
    qa=[
        ("What does cGAN stand for?",
         "Conditional generative adversarial network. Two networks train against each other: one draws rain maps, the other judges whether they look real. “Conditional” means the drawing is guided by the IFS forecast."),
        ("Why 1,000 rain maps?",
         "Enough members to give reliable probabilities, for example the chance of more than 20 mm. The number is set in the forecast configuration (forecast.yaml)."),
    ],
    next="So what data does the model actually use?",
),

"Three kinds of data feed the model": dict(
    time="10:36 · 2 min",
    key="Forecast inputs, fixed maps, and observed rain. Your stations are the independent check.",
    say=[
        "Three kinds of data go in. First, the ECMWF IFS ensemble: 50 runs of the same forecast. We do not use the 50 runs one by one. We use their average and how much they disagree, which we call the spread.",
        "Second, two fixed maps that never change: the height of the land, and where land and water are.",
        "Third, observed rain from satellites: IMERG, CHIRPS and RFE. The model learns from these, and is checked against them.",
        "Your station data was not used to train the model. That makes it the fairest independent check we have this week.",
    ],
    ask=[],
    qa=[
        ("Which observed rain is used for Rwanda?",
         "There are separate versions of the model: IMERG (every 6 hours and daily), CHIRPS (daily) and RFE (daily). Each gives a slightly different forecast."),
        ("What are the 13 weather fields?",
         "Total rain, convective rain, 2 m temperature, surface pressure, solar radiation, medium cloud, four column-water fields, water vapour, and the two wind components at 700 hPa. Codes: tp, cp, t2m, sp, ssr, mcc, tcw, tclw, tciw, tcrw, tcwv, u700, v700. The 6-hourly model also uses CAPE."),
    ],
    next="Let's follow the data from the forecast file to the rain map.",
),

"From forecast file to rain map: where today fits": dict(
    time="10:38 · 2 min",
    key="Today covers steps 2 to 5: check, combine, fix units, rescale.",
    say=[
        "This is the whole journey, in eight steps. Today we cover steps 2 to 5, shown in dark blue: check the quality, combine the 6-hour forecasts into one day, fix the units, and put everything on one scale.",
        "Step 7 is the model itself. Inside it, two parts compete. One part, the generator, draws rain maps from the forecast. The other part, the discriminator, compares them with real observed rain and tries to tell them apart.",
        "That is why the observations matter so much: they decide what “realistic” looks like. Bad observations make a bad model.",
    ],
    ask=[],
    qa=[
        ("Where is each step in the code?",
         "Step 1 is run_forecast.py. Steps 3 to 6 are in data.py and forecast_date.py. Step 8 is the denormalise function in data.py. All in the SEWAA-forecasts repository."),
    ],
    next="Let's start with step 2: checking data quality.",
),

"Checking data quality": dict(
    time="10:40 · under 1 min",
    key="Catch bad data before the model learns from it.",
    say=[
        "Part one: checking data quality. We will look at what goes wrong, five simple questions to ask of any data, and a way to flag problems at your rain gauges.",
    ],
    ask=[],
    qa=[],
    next="What actually goes wrong?",
),

"What goes wrong with weather data": dict(
    time="10:40 · 9 min (including discussion)",
    key="Every source can fail: forecast files, satellites and gauges.",
    say=[
        "Problems come from all three sources.",
        "Forecast files can arrive broken: half downloaded, with forecast hours missing, or with empty values. This really happens. On 28 January 2024, both wind maps in the forecast file arrived completely empty.",
        "Satellite rainfall has blanks over lakes and sea, comes in different units, and has larger errors over mountains. That matters for Rwanda. Satellite rain is an estimate, not a measurement.",
        "Rain gauges have their own problems: special codes for missing days, a stuck sensor repeating one value, typing mistakes, and stations read at different times.",
    ],
    ask=[
        "Which of these do you see most often in your network?",
        "How are missing days written in your archive?",
    ],
    qa=[
        ("Why would a forecast have negative rain?",
         "When the forecast is moved from ECMWF's grid to our grid (re-gridding), the interpolation can create tiny negative values. The code sets them to zero."),
        ("What happened on 28 January 2024?",
         "The 700 hPa wind maps in that day's IFS input file were entirely empty. It is noted in the code (forecast_date_MW.py) and is why an empty-value check was added."),
    ],
    next="So how do we catch these problems? Five simple questions.",
),

"Five simple questions to ask of any data": dict(
    time="10:49 · 9 min",
    key="Ask five questions: complete, possible, consistent, believable, agrees with neighbours.",
    say=[
        "Here are five questions, from the simplest to the most detailed.",
        "One: is it complete? Does the file open, with every forecast hour? Two: is it possible? Rain cannot be negative. Three: does it agree with itself? For example, showery rain can never be more than total rain, because it is part of total rain. Four: is the change believable? Look for sudden spikes, or the same value for days. Five: does it agree with its neighbours?",
        "The SEWAA code already answers question one, and part of question two: it sets impossible negative rain to zero. Questions three to five are where your knowledge of your stations can make the biggest difference.",
    ],
    ask=[
        "Which of these checks does Meteo Rwanda already run on its station data?",
    ],
    qa=[
        ("How does the code check that a file is complete?",
         "run_forecast.py downloads to a temporary file and only keeps it if it opens as a valid NetCDF file. It also checks that the forecast output has the expected forecast times."),
        ("What is “showery rain” in the model?",
         "Convective precipitation, cp. Total precipitation, tp, includes it, so cp can never be larger than tp."),
    ],
    next="Now, a practical way to apply these questions to your rain gauges.",
),

"Flag, don't delete: checking Rwanda's rain gauges": dict(
    time="10:58 · 12 min (including discussion)",
    key="Never delete an observation: keep the original value and add a flag.",
    say=[
        "The most important rule: never delete an observation. Keep the original value, and add a flag beside it. Then anyone can see what was changed, and why.",
        "Four flags are enough: zero for good, one for suspect, two for wrong, nine for missing.",
        "On the right are five simple rules to start with: turn missing codes into blanks; check values that are impossible or wetter than the station has ever been; check stuck values; check when the neighbours disagree; and make sure every daily total covers the same day.",
        "These numbers are starting values, not standards. Twenty-five kilometres and ten millimetres suit a dense network. You know your network, so please adjust them.",
    ],
    ask=[
        "At what time are your gauges read each morning?",
        "What codes does your archive use for missing days?",
        "Does Meteo Rwanda already flag suspect values? How?",
    ],
    qa=[
        ("Why not delete bad values?",
         "Some “bad” values turn out to be real, for example a genuinely extreme storm. Keeping the original with a flag means nothing is lost and the work can be checked and repeated."),
        ("Why 06–06 UTC?",
         "The cGAN's forecast day runs from 06 to 06 UTC. Rwanda is UTC+2, so that is 8 am to 8 am local time."),
    ],
    next="Once the data is checked, we need to prepare it. Part two.",
),

"Preparing the data": dict(
    time="11:10 · under 1 min",
    key="Same grid, same units, same day, before we compare anything.",
    say=[
        "Part two: preparing the data. Three steps: turn the 6-hour forecasts into one day, fix the units, and line everything up on one map and one clock.",
    ],
    ask=[],
    qa=[],
    next="Step one: from 6-hour forecasts to one day.",
),

"Step 1: turn 6-hourly forecasts into one day": dict(
    time="11:10 · 8 min",
    key="Average the four 6-hour amounts; average five snapshots with the edges counting half.",
    say=[
        "IFS gives us a value every 6 hours, but the daily cGAN needs one value for the whole day.",
        "Some fields are amounts that build up over time, like rain and sunshine. For these, we simply average the four 6-hour pieces.",
        "Other fields are snapshots at one moment, like temperature, pressure, wind and cloud. For these we average five snapshots across the day. The two at the edges count half, because they sit on the boundary between this day and the next.",
        "Finally, the spread, which tells us how much the 50 runs disagree, is combined carefully, so the forecast does not look more certain than it really is.",
    ],
    ask=[],
    qa=[
        ("What is the exact method?",
         "Amounts: the mean of the four 6-hour steps. Snapshots: the trapezium rule over five time points. Spread: the square root of the average variance. It is in load_fcst() in data.py and in forecast_date.py."),
        ("Why not just average the spreads?",
         "A simple average of standard deviations is always a little smaller than the correct combined value, so the forecast would look too confident."),
    ],
    next="Step two: making sure every source uses the same units.",
),

"Step 2: fix the units": dict(
    time="11:18 · 7 min",
    key="Every source must be in the same units, usually mm per hour, before we compare.",
    say=[
        "Every source must be in the same units before we compare.",
        "IFS gives rain in metres for each 6-hour step. We turn it into millimetres per hour. CHIRPS and RFE give millimetres per day, so we divide by 24. IMERG is already in millimetres per hour. Values that can never be negative are set to zero if they dip below it.",
        "Look at the warning at the bottom. This is the most common mistake. A 24 mm day, read by mistake as 24 mm per hour, becomes a 576 mm day: a disaster that never happened.",
    ],
    ask=[
        "Which units does your daily rainfall archive use?",
    ],
    qa=[
        ("Where are these conversions in the code?",
         "forecast_date.py for the forecast fields. For CHIRPS and RFE, dataset_config.py divides by 24 and turns blanks over water into zero."),
        ("Why does sunshine get divided by 21,600?",
         "IFS gives solar energy accumulated over 6 hours. Dividing by the 21,600 seconds in 6 hours gives watts per square metre."),
    ],
    next="Step three: one map and one clock for everything.",
),

"Step 3: one map and one clock for everything": dict(
    time="11:25 · 10 min (including discussion)",
    key="A gauge measures one point; the model gives the average for an 11 km box.",
    say=[
        "This is Rwanda as the cGAN sees it. Each square is one grid box, about 11 kilometres wide. 198 boxes cover the country.",
        "Look at the mountains in the north-west. The highest box is 3,229 metres, but Karisimbi is 4,507 metres. The grid smooths the mountains out.",
        "So a gauge on a hilltop, or in a valley, can be different from its grid box even when the forecast is good. That is not a model error. It is the difference between one point and an 11 km average. Please remember this tomorrow, when we compare forecasts with your stations.",
        "Second point: the clock. The cGAN's day runs from 8 am to 8 am Rwanda time. Station totals must cover the same day.",
        "Huye is marked because of Friday's visit to the upper-air station.",
    ],
    ask=[
        "Are any of your stations on a ridge or in a deep valley? How different do you expect them to be from their box?",
    ],
    qa=[
        ("Can we make the grid finer?",
         "Not without retraining the model. The 0.1° grid is set by the data it was trained on."),
        ("Where does this map come from?",
         "From the model's own elevation file (datasets/shared/elev.nc), drawn with the Rwanda province boundaries from the same repository."),
        ("Why is the day 06–06 UTC?",
         "The daily forecast windows start 6 hours after the 00 UTC run: lead times 6, 30, 54 hours and so on."),
    ],
    next="Now the data is checked and lined up. Next we put it all on one scale.",
),

"Putting data on one scale": dict(
    time="11:35 · under 1 min",
    key="Rescaling is like marking every exam out of 100.",
    say=[
        "Part three: putting data on one scale. Think of exams. If one exam is marked out of 10 and another out of 1,000, you cannot compare the marks until you convert both to marks out of 100. We do the same with the weather fields.",
    ],
    ask=[],
    qa=[],
    next="Let's see how different the raw values are.",
),

"Raw values are very different in size": dict(
    time="11:35 · 5 min",
    key="Without rescaling, the model would only “hear” the biggest numbers.",
    say=[
        "The model reads all its inputs as plain numbers. Surface pressure is stored in pascals, about 100,000. Cloud cover goes from 0 to 1. That is 100,000 times smaller.",
        "If we fed these in as they are, the model would pay attention almost only to pressure, because its numbers are so big. A bit like a room where one person is shouting and everyone else whispers.",
        "The grey bars are the biggest raw values. The gold bars are after rescaling. Every field ends up between about 1 and 4.",
        "Note that the left axis jumps by ten each step, so the grey bars are even more different than they look.",
    ],
    ask=[],
    qa=[
        ("Where do the scaling numbers come from?",
         "They were calculated once from the 2018 IFS forecasts and stored with the model in a small file called FCSTNorm2018.pkl."),
    ],
    next="So how do we rescale? Four simple rules.",
),

"Four simple rules, one for each kind of field": dict(
    time="11:40 · 7 min",
    key="Each kind of field gets one simple rule that suits its physics.",
    say=[
        "Each kind of field gets one simple rule.",
        "Rain is squeezed, so that one big storm does not drown out all the light rain. I will show you how in two slides.",
        "Pressure and temperature are compared with their usual value. The result tells us how unusual today is.",
        "Fields that are never negative, like water vapour and sunshine, are divided by the largest value seen. They end up between 0 and 1.",
        "Wind is divided by the strongest wind seen, and keeps its sign, so we still know the direction.",
    ],
    ask=[],
    qa=[
        ("What are the exact formulas?",
         "Rain: log10(1 + x). Pressure and temperature: (x − average) ÷ standard deviation, a z-score. Never-negative fields: x ÷ maximum. Wind: x ÷ the larger of |minimum| and maximum."),
        ("Is the spread rescaled the same way?",
         "Yes, except that the average is not subtracted from the spread, only from the ensemble average."),
    ],
    next="Let's try it on one grid box near Kigali.",
),

"Example: one grid box near Kigali": dict(
    time="11:47 · 7 min",
    key="After rescaling, numbers of very different sizes all land between about −2 and +1.",
    say=[
        "Here is one grid box near Kigali, with made-up but realistic values.",
        "Take temperature: 293 kelvin, about 20 °C. The usual value in the training data is 298.36, and the usual spread is 5.64. So we subtract and divide, and get −0.95: about one spread cooler than usual.",
        "Pressure comes out at −1.8. That is because Kigali is high up, so its pressure is lower than the average over the whole region. That is fine: the model was trained in exactly the same way.",
        "Look at the right side. Before rescaling, these numbers went from 0.155 to 85,000. Now they all sit between about −2 and +1.",
    ],
    ask=[],
    qa=[
        ("Why is the wind −0.23 and not +0.23?",
         "The east–west wind is negative when it blows from the east. 8 m/s from the east divided by the strongest wind seen, 34.59, gives −0.23."),
    ],
    next="Now, why is rain treated differently?",
),

"Why rain gets “squeezed”": dict(
    time="11:54 · 6 min",
    key="Squeezing keeps light rain visible; dry stays exactly zero.",
    say=[
        "Most of the time it does not rain. Now and then there is a very heavy storm. If we used rain as it is, the rare storms would dominate, and the model would ignore light and moderate rain.",
        "So we squeeze the big values. Look at the table. Going from 0 to 1 millimetre per hour moves the value by 0.30. Going from 50 to 100 millimetres per hour moves it by only 0.29. Light rain now counts as much as heavy rain.",
        "Dry stays exactly zero. And after the model has made its rain maps, the squeeze is undone, so the output is back in millimetres per hour.",
    ],
    ask=[],
    qa=[
        ("What is the formula?",
         "log10(1 + rain). The +1 keeps zero at zero. The reverse is 10 to the power of the value, minus 1, and the output is capped at 100 mm/h."),
    ],
    next="That completes the preparation. Part four: what to do when data is missing.",
),

"Dealing with missing data": dict(
    time="12:00 · under 1 min",
    key="First ask why it is missing, then decide what to do.",
    say=[
        "Part four: missing data. Before filling a gap, always ask why it is there. The answer changes what we are allowed to do.",
    ],
    ask=[],
    qa=[],
    next="There are three kinds of gaps.",
),

"Why data is missing changes what we may do": dict(
    time="12:00 · 8 min (including discussion)",
    key="Gaps caused by the weather itself are the dangerous ones: never just skip them.",
    say=[
        "Some gaps are just bad luck: a logger battery dies on an ordinary day. These are safe to skip, or to fill from neighbours.",
        "Some gaps are predictable: a manual gauge is not read on a public holiday, so two days arrive as one total. We can fill these using what we know, but we must split the two-day total carefully.",
        "The dangerous gaps are caused by the weather itself: the gauge overflows, or the road floods, in exactly the storm we care about most. If we simply skip those days, our records look calmer than reality, and so do our forecast scores. Flag them, and report them.",
    ],
    ask=[
        "Can you think of an example of each kind in your own network?",
    ],
    qa=[
        ("Do these kinds have technical names?",
         "Yes. Statisticians call them missing completely at random, missing at random, and missing not at random."),
    ],
    next="What does the SEWAA system itself do with gaps today?",
),

"What the SEWAA system does with gaps today": dict(
    time="12:08 · 6 min",
    key="Better no forecast than a wrong one.",
    say=[
        "The system already protects itself in three ways.",
        "First, if a forecast file cannot be downloaded properly from any of its three download sites, no forecast is made that day. Better no forecast than a wrong one.",
        "Second, in the CHIRPS and RFE runs, if some values in a forecast map are empty, the system skips the day when the problem is serious, for example when rain itself is empty. Otherwise it fills the few empty values and writes a warning to the log. That is what happened when the wind maps arrived empty in January 2024.",
        "Third, satellite rain from CHIRPS and RFE is blank over lakes and sea, and those blanks are set to zero, meaning no rain. Gauge gaps are different, as the next slide shows.",
    ],
    ask=[],
    qa=[
        ("What are the three download sites?",
         "The University of Oxford server, a mirror called megacorr, and the ICPAC data portal, tried in that order (run_forecast.py)."),
        ("What exactly counts as “serious”?",
         "A map more than 90% empty counts as dead. The day is skipped if rain, the climatology, or more than a third of the maps are dead (sanitise_fcst_input in data.py)."),
        ("Does the IMERG model have the same check?",
         "Not yet. The empty-value check runs in the CHIRPS and RFE path (forecast_date_MW.py), not in the IMERG forecast script. That is a good improvement to raise in Thursday's discussion."),
    ],
    next="So what should we do with gaps at the gauges?",
),

"Filling gaps at gauges: match the method to the weather": dict(
    time="12:14 · 6 min",
    key="Never fill the rain you use to check the model.",
    say=[
        "Temperature changes smoothly, so for a day or two we can draw a straight line between the days before and after the gap.",
        "Rain does not change smoothly. It starts and stops suddenly. So for rain, we borrow from nearby gauges or from the satellite, not from the days before and after. And we always mark the value as estimated.",
        "If a station is missing a large part of a season, it is better to leave it out of that season's scores.",
        "The most important row is the last one. The rain we use to check the cGAN must never be filled. Otherwise we are partly checking our own guesses, not the model.",
    ],
    ask=[
        "What does Meteo Rwanda do today when a station misses a day?",
    ],
    qa=[
        ("Why 20%?",
         "It is a common rule of thumb, not a standard. The important thing is to agree on one number for this validation and write it down."),
    ],
    next="And that brings us to tomorrow's scores.",
),

"Missing data changes the scores you compute": dict(
    time="12:20 · 5 min",
    key="Compare forecasts and observations only where both exist.",
    say=[
        "Tomorrow we will score the forecasts. A score is only fair if the forecast and the observation are compared on exactly the same stations and days.",
        "So we only use matching pairs: the middle of this picture, where both exist and both passed the checks.",
        "Always say how much data a score is based on: how many stations, and how many days.",
        "And check each rainy season separately, March to May and September to December, because the gaps can be worse in the wettest months.",
    ],
    ask=[],
    qa=[
        ("Which scores will we use?",
         "Tomorrow's sessions cover Bias, MAE, RMSE, Pearson correlation and CRPS, plus categorical scores. All of them use these matching pairs."),
    ],
    next="That is the end of the talking. Now it is your turn.",
),

"Hands-on": dict(
    time="12:25 · under 1 min",
    key="Work in pairs; one person in each pair should be comfortable with Python.",
    say=[
        "Please get into pairs, ideally with one person in each pair who is comfortable with Python. Make sure every pair has the files.",
    ],
    ask=[],
    qa=[],
    next="Here are the four exercises.",
),

"Four exercises, one for each idea": dict(
    time="12:25 · 25 min (leave this slide up)",
    key="One exercise for each part of today.",
    say=[
        "Four short exercises, one for each part of today. Choose the ones that interest you most; you do not have to finish all four.",
        "One: open a forecast file and check it is complete. Two: rescale the values and check that nothing is wildly large. Three: check a Rwanda rain gauge record for missing codes, impossible values, stuck values and disagreements with neighbours. Four: match a gauge to its grid box and its 8 am to 8 am rain, and compare it with the satellite and the cGAN.",
        "I will walk around to help. Leave this slide up during the exercises. At 12:50, move on to the summary.",
    ],
    ask=[],
    qa=[
        ("Is there code to start from?",
         "Yes: the backup slide at the end (slide 31) has a starter script for exercises one and two."),
        ("What data do we need for exercise three?",
         "A daily rainfall record from one or two Meteo Rwanda stations. Arrange this with a Meteo Rwanda colleague before the session."),
    ],
    next="At 12:50: let's bring it together.",
),

"Five things to remember": dict(
    time="12:50 · 3 min",
    key="Check, line up, rescale with the model's numbers, think before filling, and flag every change.",
    say=[
        "Five things to remember.",
        "One: check data before you use it. Two: line everything up: same grid, same units, same day. Three: rescale with the model's own numbers, never with new ones. Four: ask why data is missing before you fill it, and never fill the rain you use to check the model. Five: flag, don't delete.",
        "On the right is a short checklist you can use before any data reaches the cGAN.",
    ],
    ask=[],
    qa=[],
    next="Thank you. Let's take your questions.",
),

"Thank you · Murakoze": dict(
    time="12:53 · 7 min",
    key="Questions, and please share your own checks.",
    say=[
        "Thank you. Murakoze.",
        "I would love to hear your questions. And if Meteo Rwanda already uses its own checks or thresholds for station data, please share them. They belong in the workshop report and in the plan for running the cGAN operationally.",
        "After lunch, at 14:00, we move on to running and testing the cGAN model itself.",
    ],
    ask=[
        "What checks do you already run on your station data?",
    ],
    qa=[
        ("Where can we see the code?",
         "github.com/icpac-igad/SEWAA-forecasts."),
    ],
    next="Lunch, then the practical session at 14:00.",
),

"Backup slides": dict(
    time="Only if asked",
    key="More detail for technical questions.",
    say=["Only show these slides if someone asks for more technical detail."],
    ask=[],
    qa=[],
    next="",
),

"Backup: how the training examples are chosen": dict(
    time="Only if asked · 3 min",
    key="Training sees more rain than nature does, so checking must use every day.",
    say=[
        "Most days and most places are dry. If training examples were chosen at random, the model would mostly learn “no rain”.",
        "So the training takes small pieces of the map, sorts them from dry to wet, and picks the wetter pieces more often: 40, 30, 20 and 10 percent from the four classes, from driest to wettest.",
        "Because training sees more rain than nature does, when we check the model in Rwanda we must use every day, as it really happened.",
    ],
    ask=[],
    qa=[
        ("Where is this in the code?",
         "tfrecords_generator.py and config.yaml (training_weights: 0.4, 0.3, 0.2, 0.1). Training years 2018–2021."),
    ],
    next="",
),

"Backup: rules for the scaling numbers": dict(
    time="Only if asked · 3 min",
    key="The scaling numbers are part of the model: never recalculate them.",
    say=[
        "The scaling numbers are part of the model. They were calculated once, from the 2018 forecasts, and must never be recalculated on new data.",
        "The forecast must use exactly the same numbers the model was trained with.",
        "The file is easy to damage: the project notes that opening it with Windows line endings corrupts it, and the forecast then fails to start.",
        "Each version of the model, IMERG, CHIRPS and RFE, has its own scaling file.",
    ],
    ask=[],
    qa=[
        ("Where is the file?",
         "FCSTNorm2018.pkl, under datasets/<name>/24h in the repository, for example datasets/imerg/24h."),
    ],
    next="",
),

"Backup: a starter check script for one forecast file": dict(
    time="Only if asked · during exercises 1 and 2",
    key="Four short blocks of code answer the four questions on the right.",
    say=[
        "For colleagues who use Python. The four blocks of code answer the four questions on the right: is the file complete, are there empty or impossible values, does rain agree with itself, and is temperature rescaled correctly.",
        "In the output, NaN means an empty value. tp is total rain, cp is showery rain, t2m is temperature at 2 m, sp is surface pressure, u700 and v700 are winds at 700 hPa.",
    ],
    ask=[],
    qa=[
        ("Has the script been tested?",
         "Yes, on a file with the same structure as the real IFS forecast files. Change the file name to the day you want to check."),
    ],
    next="",
),
}
