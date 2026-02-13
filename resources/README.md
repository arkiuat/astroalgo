# ΔT, leap seconds, and length-of-day

As of 2026 February 12, the file resources/delta-tee is the master database for
delta-tee lookups from 1657.00 to 2033.75. This is currently based on USNO data
only. Use two-value linear interpolation on the two bracketing values in the
table for that range; use the polynomial approximations outside that range.

The file resources/delta-tee is structured as follows:

 * 2026.25 to 2033.50: predicted values, 4 per year at .0, .25. .5. & .75
 * 1973.00 to 2026.00: recorded values, 12 per year at .0, 08, 17, 25, 33, 42, 5,
   58, 67, 75, 83, & .92
 * 1657.0 to 1972.5: historical values, 2 per year at .0 and .5

Lookup:
 * predicted: 8 years, 29 values, up to 4 per year
 * recorded: 54 years, 637 values, up to 12 per year
 * historidcal: 316 years, 632 values, up to 2 per year

1298 values total: six buckets
 * 2026-2033 predicted: 29 values
 * 2024-2026 recorded: 25 values (2 yrs plus Jan 2026)
 * 2017-2023 recorded: 84 values
 * 2003-2016 recorded: 168 values
 * 1973-2002 recorded: 360 values
 * 1657-1972 historical: 632 values

Remember that $year here includes a fractional part!
 4 * ($year - 2025)
12 * ($year - 2023)
12 * ($year - 2016)
12 * ($year - 2002)
12 * ($year - 1972)
 2 * ($year - 1656)

It's probably faster just to have a hash with 1298 entries, but if you
really want to know, you can test both approaches easily enough.



## data ranges (needs updating)

ALSO SEE NEWLY FOUND USNO SOURCES FOR MORE RECENT DATES THAN 1984.5!!

Different sources have different ranges, frequencies, and
precisions:

source                         range          frequency  precision
                                               (years)      (s)
----------------------     ---------------   ----------- ---------
leap seconds               1972 to present        0.5       1
Sauter 5                   1951 to 2019           0.5       0.01
Meeus 1998, Table 10.A     1620 to 2010           2         0.1
usno.mil 4                 1956 to 1984.5         0.5       0.001
usno.mil 3                 1820 to 1955.5         0.5       0.01
Sauter 4                   1851 to 1950           1         0.01
Sauter 3                   1800 to 1850           1         0.1
usno.mil 2                 1720 to 1819.5         0.5       0.1
Sauter 2                   1600 to 1790          10         1
usno.mil 1                 1657 to 1719.5         0.5       1
Sauter 1                  -2000 to 1500         100        10


### range overlaps

1 source    2019-present
2 sources   2010-2019
3 sources   1985-2010
4 sources   1972-1984.5
3 sources   1657-1972
2 sources   1620-1656
1 source   -2000-1620

### range overlap detail

1 leap-seconds only           2019-present    constant 69
2 leap-seconds and Sauter 5:  2010-2019
3 both the above and Meeus:   1985-2010
4 above three and usno.mil 4: 1972-1984.5     most overlap
3 above 4 less leaps:         1956-1972
3 same but usno.mil 3         1951-1955.5
3 same but Sauter 4           1851-1950
3 same but Sauter 3           1820-1850
3 same but usno.mil 2         1790-1819.5
3 same but Sauter 2           1720-1790
3 same but usno.mil 1         1657-1719.5
2 Sauter 2, Meeus             1620-1656
1 Sauter 2                    1600-1620
1 Sauter 1                   -2000-1500



So for the data sources you have so far, you'd need max four (4) columns

Meeus data will need to be entered by hand, apparently.



## sources

### found more recently

    https://maia.usno.navy.mil/ser7/deltat.preds
    https://maia.usno.navy.mil/ser7/deltat.data

These fill in the data after 1984.5, where USNO's historic data
ends.

### found earlier

At this point we probably want to extract the Meeus values that I've
typed in into a separate source file, which may or may not later be
added to. Keeping the sources separate, and programmatically combining
and collating them, seems to be the way to go.


source for ∆T data:
    `https://maia.usno.navy.mil/ser7/deltat.data`
    `https://maia.usno.navy.mil/ser7/historic_deltat.data`
    `https://maia.usno.navy.mil/ser7/deltat.preds`

source for all three USNO categories:
    `https://maia.usno.navy.mil/products/deltaT`

more complex products at higher precision:
    `https://maia.usno.navy.mil/products/daily`

In the file 'collated-deltat' I have combined for comparison data from
the usno.navy.mil table, from Table 10.A in Meeus 1998, and from the
well-known UTC leap-second data. The leap-second data is extended back
before 1972 based on John Sauter's 2026 paper:

    `https://www.systemeyescomputerstore.com/leap_seconds/proleptic_UTC.pdf`

Sauter's paper says "Using historical records of astronomical
observations, F. R. Stephenson, L. V. Morrison, C. Y. Hohenkerk, and
M. Zawilski have estimated the values of ΔT from the year −2000 to 2500
[Stephenson et al., 2016]." and this is the apparent source of these
values (a URL given for a publication of this was a deadlink at the
time of this writing).


### leap seconds

The leap seconds table gives the count for each leap second, in
the style of "Unix time," except that this is of course not Unix
time (which ignores leap seconds).  This is a count of TAI seconds
since the moment
    TAI 1970-01-01T00:00:00
which is the same moment as
    UT 1969-12-31T23:59:50

This count is mildly interesting because it corresponds to the
numeric values of Raku's `Instant` class, but it would probably
be more useful to have the JDE for the beginning and end of each
leap second.  (In contrast, it would be pretty useless to have
such a table in UT Julian days: recall that JDE refers specifically
to Julian day in dynamical or ephemeris time (nowadays officially
called Terrestrial Time, called TD by Meeus).
