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
