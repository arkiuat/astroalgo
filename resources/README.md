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
