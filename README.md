# implementations of astronomical algorithms

This is an attempt to produce a usable Raku library of implementations
of the various algorithms and data structures documented in Jean
Meeus 1998 *Astronomical Algorithms* 2nd ed.  (People may be
used to seeing this cited as Meeus 1991, which is the date of
the 1st ed.)  

Currently this project is on hold while I'm making some PRs to add 
functionality to the existing Math::Angle module.

## some peculiarities

UFrac whole turns are the preferred non-radian representation for
angles and times-of-day because when this format is used for both,
longitude may be directly added to or subtracted from the time-of-day
as a local-time correction without any modification to either
datum.  This applies both to sidereal and solar time.  Conversion
to other units may be carried out simply by multiplying the whole
turn by 2π (rad), 360 (decimal degrees), or 24 (decimal hours).
Conversion to the former (rad) is necessary in order to apply
trigonometric functions, while the latter two are useful for I/O
in order to meet human cultural expectations, in particular for
the input of data from other printed ephemeris output.

## current todos

* planning to bring in babylonian IO routines from rktcal, as
  soon as I've separated them out into a free-standing module.
  These will automate conversions to, from, and between the two
  common babylonian formats (hour-minute-second and
  degree-minute-second), and UFrac whole turns. These formats are 
  used to express both angles (e. g. right ascension) and times-of-day 
  e. g. sidereal time), and have some special handling such as
  sign denotation by direction for latitude (N+, S-), and sign
  denotation in *either direction* for longitude (Meeus E- W+,
  IAU E+ W-). These will also implement radians, decimal hours, and 
  decimal degrees, as all of these are directly proportional to
  UFrac whole turns (modulo the aliquot count), and of course
  radian representation is necessary for trigonometric
  functions.

* currently working on code for correct handling of significant
  figures (i. e. eliminating false precision whereever possible)
  This is supposed to end up living under Math::Precision and will
  probably be put up on the ecosystem as an independent module
  once it's ready.

* these are needed to properly test the interpolation 
  algorithms documented in ch 3, which are useful because there
  are situations in which caching an ephemeris of an interval of
  particular interest and then acquiring further details by
  interpolation would be the most efficient implementation (namely,
  situations in which obtaining the detailed results within the
  interval of interest must be repeated many times).
