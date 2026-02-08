# notes on JD, JDE, Gregorian calendar, Julian calendar

Meeus makes the following distinction:
JD is the UT1 count in natural (variable-length) nycthemera
JDE is the TD count in fixed nycthemera of exactly 86400 s (SI) each
(So expressions in Julian centuries will correspond to JDE, not JD.)
JDE stands for "Julian day - Ephemeris", as in Ephemeris Time.

Since the IAU recommends that JD only be used to represent TT (FKA
Ephemeris Time, Meeus's TD), the jd() presented here assumes that
the Gregorian arguments are already in TT.  A separate wrapper
jde() function will be added that assumes UT1 or UTC input and
subtracts delta-tee internally before returning the result.  ("Will
be" because delta-tee function is NYI.)  Likewise, two separate
roman-date() functions (named what and what?), one that adds
delta-tee internally to provide a UT gregorian from JDE input and
another that assumes that gregorian Terrestrial Time is wanted
(or, less usually, that a UT JD has been provided as argument).

In the algorithm as written out in the book
* INT is explicitly defined as .floor (however, the algorithm given
  does not apply INT to any negative numbers, so we don't actually
  make any use of this stipulation). Note that Raku's implementation of
  div and mod is currently buggy: do not use either of these on
  non-positive or non-integer arguments (the latter is the live
  possibility here which has resulted in actual bugs).
* per p. 59 of the book, no dates are ever recorded as 1582-10-05 nor
  1582-10-14, nor any of the days between the two. Ephemerides that
  cover the 16th c. CE are expected to normalize accordingly. (And
  this means that while we use 1582-10-08T12 below, we could just as
  easily have used any date within this range.)
* In the year argument, use 0 for 1 BCE, use -1 for 2 BCE, etc.





## conventions (relevant to JD/Gregorian/Julian)

### parameter names

* $jd means TD in Julian days (JDE)
* $jy means TD in Julian years (JDE/365.25)
* $jc means TD in Julian centuries (JDE/36525)
* $jmil means TD in Julian millennia (JDE/365250)
* $jmyr means TD in Julian myriennia (ten thousand Julian years, JDE/3652500)

JDE is the Julian Day in TD, and TD is Meeus's usual term for what
used to be known as Ephemeris Time and is now officially known as
Terrestrial Time (UT1 + 69 s since 2017 until sometime currently
in the future).

Furthermore, these are all specified from an appropriate epoch,
usually J2000.0 == JDE 2451545.0

## some peculiarities

### 1

### 2

### 3

## other conventions

JDE stands for "Julian day - Ephemeris", as in Ephemeris Time, which
is what we used to call TT, which Meeus calls TD.

The expressions Julian year, Julian century, Julian millennium all
refer to multiples of a standardized year of exactly 365.25 days
of exactly 86400 seconds each. Whenever time is given in any of
these units, it is always understood to be TD that is given, not
UT1 nor UTC.

This implies that whenever we are converting from Gregorian to JD
in order to produce a quantity that is specified in JDE, Julian
centuries, Julian millennia, or Julian years, we should add the
value of ∆T at that time. For years 2017-2026 (and probably several
more after that), ∆T in nychthemera is 69/86400 = 23/28800, which
works out to 0.00079861. Likewise, when converting back from our
calculations, ∆T must be subtracted to report ordinary civil time.


## ToDos

### current

* add jde() and write tests for it (including the "additional
  tests" described below for jd()

* add functions to get DateTime back from jd and jde

* write additional tests for jd() (more BCE years etc, dates in 1582, etc)

* add error checks to warn when near the edge of the range-of-accuracy,
  and to fail when well outside of it.  Provide a :force option
  to quiet the warning and turn the failure into a warning.  See
  Astro::Obliquity::equator-ecliptic-mean-obliquity-cubic for an
  example of this.

### completed
