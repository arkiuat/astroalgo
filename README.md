# implementations of astronomical algorithms

This is an attempt to produce a usable Raku library of implementations
of the various algorithms and data structures documented in Jean
Meeus 1998 *Astronomical Algorithms* 2nd ed.  (People may be
used to seeing this cited as Meeus 1991, which is the date of
the 1st ed.)

Currently this project is on hold while I'm making some PRs to add
functionality to the existing Math::Angle module.

## some peculiarities

### sign of geographic longitude

Note that Meeus in particular feels that the longitude of the
central meridian of a planet being observed should increase with
time, even when we're talking about Earth which most of us never
observe this way, and so refuses to follow the IAU's 1982 resolution
bringing the sign of geographical longitude into accordance with
geographer's practice.  For Meeus, W is + and E is -: a negative
longitude is east of the prime meridian, and a positive longitude
is west.  In all other usages of geographic longitude, the opposite
is true (E+, W-).  If we are going to follow the convention, we
can convert longitudes directly to and from timezone offsets without
changing sign, but if we follow Meeus's usage, we will need to
multiply by -1 in each direction.

### avoiding the sign-of-longitude dispute

In general, we'll be relying on the Math::Angle module (after turns
and H:M:S are added to it) for all angle-handling.  This module
has the flexibility to deal with both Meeus's preferred assignment
of signs for longitude (E- W+) and the IAU's preference (E+ W-).
(This disagreement is just one reason why I avoid signed longitudes
and internally always represent any longitude as a positive angle
in range [0..2π).)

### turns are preferred unit for hour-angle, longitude, and similar

Turns, constrained as positive rather than symmetric (to use the
terminology of Math::Angle), are the preferred non-radian unit of
angle for longitudes and times-of-day (in JD representation),
because when this format is used for both, longitude may be directly
added to or subtracted from the time-of-day as a local-time
correction without any modification to either datum.  This applies
both to sidereal and to mean solar time.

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

* generic cubic(A, B, C) and quadratic(A, B, C D) functions that generate
  closures expecting as argument T (= Julian centuries) and that
  both use Horner's method to compute their respective polynomials
