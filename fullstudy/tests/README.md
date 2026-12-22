# Test fixture

`SYNTHETIC_addendum_fixture.json` is **invented data**. It contains no real
respondents and no real answers. It exists only to exercise `R/09_addendum_analysis.R`
before addendum fieldwork takes place, so the script can be shown to run rather
than assumed to.

To run the script against it:

```sh
cp tests/SYNTHETIC_addendum_fixture.json data/raw/addendum_raw.json
Rscript R/09_addendum_analysis.R
rm data/raw/addendum_raw.json          # do not leave it next to real data
```

Delete the copy afterwards. A report generated from this fixture must never be
circulated: it would read as findings and it is fiction.

## Qualitative fixture

`SYNTHETIC_qual_fixture/` holds eleven invented exports, one per qualitative and
facility instrument. Same rule as the addendum fixture: it is fiction, it exists
only so `R/11_qual_analysis.R` can be shown to run, and a report generated from
it must never be circulated.

```sh
mkdir -p data/raw/qual && cp tests/SYNTHETIC_qual_fixture/*.json data/raw/qual/
Rscript R/11_qual_analysis.R
rm -rf data/raw/qual                   # do not leave it next to real data
```

Note that the fixture's question variable names are invented, so the framework
matrix it produces is thin. On real exports the matrix picks up every numbered
question in each guide.
