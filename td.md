# notes on TD, ∆T, and UT.

Meeus does not distinguish between TDT/TT and TDB because they differ
from one another by at most 1.7 ms, and refers to them jointly as TD.
This TD (Dynamical Time, but with the French acronym ordering) is to
be understood as a direct historical continuation of Ephemeris Time.
The difference TD - UT is referred to as ∆T.

Before 1955.5, the values are derived from records of lunar occultations
(and before some earlier point in history, just lunar eclipses). From that
point forward, the values are recorded by comparison of TAI to UT1.
This means that the uncertainty in ∆T increases with remoteness in time,
as shown in this table. The first column is CE year number, the second and
third are uncertainties in time and geographic longitude, given in SI seconds
and degrees of angle respectively.

CE year   s    longitude
 -1000   636     2.65°
  -500   431     1.79°
     0   265     1.10°
  +500   139     0.58°
 +1000    54     0.22°
 +1200    31     0.13°
 +1300    20     0.08°
 +1600    20     0.08°
 +1700     5     0.021°
 +1800     1     0.004°
 +1900     0.1   0.0004°
source: https://eclipse.gsfc.nasa.gov/SEcat5/uncertainty.html and
https://eclipse.gsfc.nasa.gov/LEcat5/uncertainty.html

No measurements of ∆T are available before 1000 BCE, so it may be treated as
we treat the future (other than immediate future), with data given only in
TD. For conjectural activities, both periods (distant past and non-immediate
future) are covered by a model of Huber (2000) may be used to estimate
uncertainties, which we may apply to the results of any polynomial model for
the actual ∆T in such times (again: any reference to ∆T or UT before 3000
years ago or after a few decades into the future must be treated as purely
conjectural).

Currently ∆T ~ 69 s (and has been since 2017). At time of publication, Meeus
gave an estimate for ∆T in 2015 of 80 s, far too high (I do not know if this
dates to 1998 or all the way back to 1st edition 1991 and was not updated).
My plan is to throw an error for attempts to look up ∆T very many years in
the future and just stick to TD only for dealing with future events.

Meeus's Table 10.A gives the value for the *beginning* of the even-numbered
years from 1620 to 2010, so interpolation should be used at other dates.
Now here pymeeus lets me down, ignoring the table of historical data and
instead choosing to use NASA's polynomials for *all* ∆T values before 1972
and in the future. My plan is to use these to generate tables which I can
compare to the best published tables I can find, to judge for myself how
these polynomials compare to a purely table-driven approach. If they are
very good, then they represent a lossless compression of the actual table
data, which means they're worth using.

## conventions (specifict to TD/UT)

### parameter names (specific to TD/UT)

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

## some peculiarities (specific to TD/UT)

### 1

### 2

### 3

## other conventions

Meeus uses TD to represent both TT and TDB, not distinguishing
these two, since they never differ by more than 1.7 ms.  Meeus
does make the following distinction: JD is the UT1 count in natural
(variable-length) nycthemera, but JDE is the TD count in fixed
nycthemera of exactly 86400 s (SI) each.

JDE stands for "Julian day - Ephemeris", as in Ephemeris Time, which
is what we used to call TT. For the difference between UT1 and TT,
∆T tables need consulting: currently (since 2017) ∆T ~ 69 s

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

definitions (note that UTC is undefined before 1970 (?))

∆T   = ET  - UT1             (TT fka TDT fka ET)
TAI  = ET  - 32.184 s
DUT1 = UT1 - UTC
L    = TAI - UTC - 10 s      (L is the number of leap seconds elapsed)

rephrased definitions

ET   = TAI + 32.184 s
TAI  = ET  - 32.184 s
ET   = UT1 + ∆T
UT1  = ET  - ∆T
UTC  = UT1 - DUT1
UT1  = UTC + DUT1
TAI  = UTC +  L  + 10 s
UTC  = TAI -  L  - 10 s

derived relations not involving ΔT nor DUT1

ET   = UTC +  L  + 42.184 s
UTC  = ET  -  L  - 42.184 s
L    = ET  - UTC - 42.184 s

derived relations involving ΔT

UT1  = TAI - ∆T + 32.184 s
TAI  = UT1 + ∆T - 32.184 s

derived relations involving DUT1

UT1  = TT  + DUT1 - L - 42.184 s
UT1  = TAI + DUT1 - L - 10 s

derived relations involving both ΔT & DUT1

L    = ∆T  + DUT1        - 42.184 s
ET   = UTC + DUT1 + ∆T
TAI  = UTC + DUT1 + ∆T   - 32.184 s
∆T   = ET  - UTC - DUT1
∆T   = L   - DUT1        + 42.184 s



## ToDos

### current

* add ∆T functions (both directions) to Astro::Time, and add jde()

* add error checks to warn when near the edge of the range-of-accuracy,
  and to fail when well outside of it.  Provide a :force option
  to quiet the warning and turn the failure into a warning.  See
  Astro::Obliquity::equator-ecliptic-mean-obliquity-cubic for an
  example of this.

* add functions to get DateTime back from jd and jde

* write additional tests for jde() (more BCE years etc, dates in 1582, etc)

* finish adding equation-of-time so you can test Astro::Sun::mean-longitude

### completed

