# implementations of astronomical algorithms

ASTROALGO IS AN INCOMPLETE WORK IN PROGRESS.

AstroAlgo is an attempt to produce a usable Raku library of
implementations of the various algorithms and data structures
documented in Jean Meeus 1998 *Astronomical Algorithms* 2nd ed.
(People may be used to seeing this cited as Meeus 1991, which is
the date of the 1st ed.)

## note to self

Sometime in February this got bogged down in fine-tuning the
handling of ∆T, and hasn't been worked on since the beginning of
March (it's now the end of May).

The plan now is to go back and take up less niggling matters, such
as:

* rise/set/transit times,
* phases and percent illumination of Moon,
* perigee/apogee, and perhaps
* equinox/solstice times,

and then once those are implemented, to finish the fine-tuning of
∆T-handling.

CHANGE IN PROGRESS: Within the limited precision that we are aiming
for here, the following are identical:

* TD (Meeus's Temps Dynamique),
* TT (Terrestrial Time),
* TDT (predecessor of TT), and
* ET (predecessor of TDT).

These are all discussed below in the subsections "parameter names"
and "other conventions".  Such a proliferation of acronyms means
that I can pick the one that I prefer, and I prefer ET to TD (ET
was officially in use from 1950ish until 1976, and continued
informally in use long after 1976, and is still needed in order
to read and interpret historical documents).

SO REWRITE ALL THE FOLLOWING in terms of ET (Ephemeris Time) only,
after briefly explaining Meeus's idiosyncratic use of "TD".

## conventions

### parameter names

JDE is the Julian Day in TD, and TD is Meeus's usual term for what
used to be known as Ephemeris Time and is now officially known as
Terrestrial Time (UT1 + 69 s since 2017 until sometime currently
in the future).

Furthermore, these are all specified from an appropriate epoch,
usually J2000.0 == JDE 2451545.0

* $jd means TD in Julian days (JDE)
* $jy means TD in Julian years (JDE/365.25)
* $jc means TD in Julian centuries (JDE/36525)
* $jmil means TD in Julian millennia (JDE/365250)
* $jmyr means TD in Julian myriennia (ten thousand Julian years, JDE/3652500)

## some peculiarities

### sign of geographic longitude

Note that Meeus in particular feels that the longitude of the
central meridian of a planet being observed should increase with
time, even when we're talking about Earth, which most of us never
observe this way, and so he refuses to follow the IAU's 1982
resolution bringing the sign of geographical longitude into
accordance with geographer's practice.

For Meeus, W is + and E is -: a negative longitude is east of the
prime meridian, and a positive longitude is west.

In most other current usages of geographic longitude, the opposite
is true (E+, W-).

### avoiding the sign-of-longitude dispute

In general, we'll be relying on the Math::Angle module for all
angle-handling.  This module has the flexibility to deal with both
Meeus's preferred assignment of signs for longitude (E- W+) and
the IAU's preference (E+ W-).  Personally, I prefer to use only
unsigned longitudes in range [0..2π) but this does not allow us
to sidestep this disagreement, because the direction of increase
is reversed regardless of unsignedness.

### turns are preferred unit for hour-angle, longitude, and similar

Turns, constrained as positive rather than symmetric (to use the
terminology of Math::Angle), are the preferred non-radian unit of
angle for longitudes and times-of-day (in JD representation),
because when this format is used for both, longitude may be directly
added to or subtracted from the time-of-day as a local-time
correction without any modification to either datum.  This applies
both to sidereal and to mean solar time. The dispute over the
convention discussed above controls whether we add when converting
from prime-meridian time to local time and subtract when converting
from local to prime-meridian (the geographic convention), or do the
opposite (Meeus's convention).

Regardless of my preferences, the many coefficients given in Meeus's
book are all calibrated to produce angles measured in degrees, so
we're stuck with computing in that form, even though we'd prefer
turns and radians only.  Math::Angle stores all angles internally
as radians and readily produces output in any of radian, turn,
degree, HMS, decimal hour, or grad.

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


## ToDos

### current

* ch 15: rising, transit, and setting

* ch 48, illuminated fraction of Moon's disk

* ch 49, phases of the Moon

* ch 50, perigee and apogee of the Moon

* ch 27, equinoxes and solstices

* change ∆T tables to enable direct lookup either from given JDE
  or given Roman date. https://maia.usno.navy.mil/products/deltaT

* fix bug in roman-date (which comes from the delta-t lookup,
  which is why I want to reconfigure the delta-t tables as above
  first)

* finish adding equation of time (ch 28) so you can test Astro::Sun

* add functions to get DateTime back from jd and jde

* write additional tests for jde() (more BCE years etc, dates in 1582, etc)
  Astro::Sun::mean-longitude

* improve on rather unsatisfactory handling of ΔT in
  Astro::Time::roman-date() (and jde() for that matter)

* finish transformation of coordinates (ch 13)

* write explicit tests for Math::Horner

* ch 25, solar coordinates

* ch 22: finish implementing the full-accuracy versions in Astro::Nutation

* ch 21, precession

* ch 23: apparent place of a star [[ABERRATION calculations]]

* ch 16, atmospheric refraction

* add error checks to warn when near the edge of the range-of-accuracy,
  and to fail when well outside of it.  Provide a :force option
  to quiet the warning and turn the failure into a warning.  See
  Astro::Nutation::equator-ecliptic-mean-obliquity-cubic for an
  example of this.

* add an augmented DateTime class that is labeled with an
  enumeration of <UT TT> and possibly TAI, UTC, GPS, and others.
  For this purpose we are (so far) considering UT==UT1 and TT==TDB
  (and ET and TDT and Meeus's TD). The "augmentation" might be
  that the new class *has* a DateTime instead of *does*
  DateTime. (Recall delegation of method calls?)

* modify the Math::Angle TWEAK submethod so that it will also take
  named arguments Str :$hms and Str :$dms to perform the functions of
  from-hms() and from-dms(), which are currently subs not available in
  method calls.

* add .sec and .min methods (currently get .sec by calling .deg * 60 * 60)
  But how to disambiguate arcseconds from "time" seconds here?
  There probably needs to be better general solution for this
  disambiguation (and for minutes too) across the entire module.

* limit false precision by returning
    Math::Angle.new(:rad( $result.rad.round($p)))
  where $p is the precision limit stated by Meeus. For example, if Meeus says
  the function is accurate to within 2 arcseconds, then
    $p = Math::Angle.new(:sec(2)).rad
  and the final return value for the function would be
    Math::Angle.new(:rad(
        $result.rad.round(Math::Angle.new(:sec(2)).rad)
    ))

* ACTUALLY we don't want to do the above because of the double-rounding problem.
  INSTEAD provide a :f (final) flag, so that this rounding is done only for the
  final step, e.g. Astro::Moon::mean-longitude(jc(2026,2,3)) vs.
  Astro::Moon::mean-longitude(jc(2026,2,3), :f). Only the latter will do the
  rounding specified above.

* working on code for correct handling of significant figures
  (i. e. eliminating false precision whereever possible) This
  is supposed to end up living under Math::Precision and will
  probably be put up on the ecosystem as an independent module
  once it's ready.

* these are needed to properly test the interpolation
  algorithms documented in ch 3, which are useful because there
  are situations in which caching an ephemeris of an interval of
  particular interest and then acquiring further details by
  interpolation would be the most efficient implementation (namely,
  situations in which obtaining the detailed results within the
  interval of interest must be repeated many times).

* rewrite the last four bullet points into a single unified
  bullet point (and note what you found out about detecting
  postradix precision on input being difficult in cases like
  x.0)

### completed

* add jde(), combining jd() into it as a single sub

* add ∆T functions (both directions) to Astro::Time

* add turns and HMS to Math::Angle

* Math::Horner (implementation only, only implicit tests so far)

* the lower-accuracy version of nutation & obliquity

* implement both mean and apparent sidereal time

* Astro::Moon now gives the long, lat, and distance of the Moon

* change the horner polynomial functions (and their uses in
  Astro::Moon and possibly Astro::Nutation) so that instead of
  taking the coefficients and producing a sub that does the thing,
  they take the coefficients *and* the argument, and just do the
  thing.

* rename jc() to jc2k()

* there are some duplicated sub names in Astro::Moon and Astro::Nutation,
  and I expect they will crop up again, so I want to regularize their
  naming. Make the following name changes, while continuing to note
  prominently in the comments what Meeus calls these things, both the
  phrase (which is the basis of the current/old sub names) and the letter
  used.

  Note that the object whose angle is measured is listed first, and
  second is the origin-direction from which the angle is measured.
  I've omitted the infix '-angle-' from the first four, because these
  subs are all clearly marked as returning Math::Angle objects.

  1. moon-sun-mean-elongation D    ->          moon-sun-mean
  2. sun-mean-anomaly M            ->          earth-perihelion-mean
  3. moon-mean-anomaly M'          ->          moon-perigee-mean
  4. moon-argument-of-latitude F   ->          moon-node-mean
  5. moon-mean-longitude           ->          moon-longitude-mean
  6. greenwich-mean-sidereal       ->          sidereal-greenwich-mean
  7. ut0greenwich-mean-sidereal    ->          ut0sidereal-greenwich-mean
  8. earth-mean-obliquity          ->          earth-obliquity-mean
  9. earth-true-obliquity          ->          earth-obliquity-true
 10. sun-mean-longitude            ->          sun-longitude-mean
 11. mean-longitude                ->          longitude-mean
