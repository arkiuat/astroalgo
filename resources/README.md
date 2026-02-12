At this point we probably want to extract the Meeus values that I've
typed in into a separate source file, which may or may not later be
added to. Keeping the sources separate, and programmatically combining
and collating them, seems to be the way to go.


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

source for ∆T data:
    `https://maia.usno.navy.mil/ser7/historic_deltat.data`

In the file 'delta-tee' I have combined for comparison data from
the usno.navy.mil table, from Table 10.A in Meeus 1998, and from the
well-known UTC leap-second data. The leap-second data is extended back
before 1972 based on John Sauter's 2026 paper:

    `https://www.systemeyescomputerstore.com/leap_seconds/proleptic_UTC.pdf`

Sauter's paper says "Using historical records of astronomical observations,
F. R. Stephenson, L. V. Morrison, C. Y. Hohenkerk, and M. Zawilski have estimated
the values of ΔT from the year −2000 to 2500 [Stephenson et al., 2016]." and this
is the apparent source of these values (a URL given for a publication
of this was a deadlink at the time of this writing).
