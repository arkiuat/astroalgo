# implementations of astronomical algorithms

This is an attempt to produce a usable Raku library of implementations
of the various algorithms and data structures documented in Jean
Meeus 1998 *Astronomical Algorithms* 2nd ed.  (People may be
used to seeing this cited as Meeus 1991, which is the date of
the 1st ed.)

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

In all other usages of geographic longitude, the opposite is true
(E+, W-).

### avoiding the sign-of-longitude dispute

In general, we'll be relying on the Math::Angle module (after turns
and H:M:S are added to it) for all angle-handling.  This module
has the flexibility to deal with both Meeus's preferred assignment
of signs for longitude (E- W+) and the IAU's preference (E+ W-).
It would be nice if our convention of using only unsigned longitudes
in range [0..2π) allowed us to sidestep this disagreement, but
unfortunately it reverses the direction of increase and is not
limited to the signed/unsigned distinction.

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

## other conventions

Meeus uses TD to represent both TT and TDB, not distinguishing
these two, since they never differ by more than 1.6 ms.  Meeus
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


## current todos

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

* adding turns and HMS to Math::Angle [DONE]

* sidereal time & transformation of coordinates

* generic cubic(A, B, C) and quadratic(A, B, C D) functions that
  generate closures expecting as argument T (= Julian centuries)
  and that both use Horner's method to compute their respective
  polynomials 

  quadratic has three parameters (coefficients)
  cubic has four parameters
  quartic has five parameters
  quintic has six parameters

  sub horner-quintic (Real $a, Real $b, Real $c, Real $d, Real $e, Real $f) {
        sub (Real $x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f))))
        }
  }

  sub horner-quartic (Real $a, Real $b, Real $c, Real $d, Real $e) {
        sub (Real $x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * $e)))
        }
  }

  sub horner-cubic (Real $a, Real $b, Real $c, Real $d) {
        sub (Real $x) {
                $a + $x * ($b + $x * ($c + $x * $d))
        }
  }

  sub horner-quadratic (Real $a, Real $b, Real $c) {
        sub (Real $x) {
                $a + $x * ($b + $x * $c)
        }
  }

  sub horner-linear (Real $a, Real $b) {
        sub (Real $x) {
                $a + $x * $b
        }
  }

  sub solar-mean-longitude = horner-quintic( 280.4664567,
                                          360007.6982779,
                                               0.03032028,
                                               1/  49931,
                                              -1/  15300,
                                              -1/2000000 );

