unit module Astro::Time:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Date::Calendar::Julian; #= needed for backconversion from JD before 1582
# JD routines -- NOT FOR PUBLICATION
# just for comparison, as Raku already implements these for us
# (this turned into a whole separate project called Rktjd, so
# when you rip this stuff, you can put any parts of it worth
# saving in there)
#
# The jd() sub defined below is agnostic to timescale; after adding a delta-tee
# function we can define a jde() that will convert from UT to TD before applying
# jd().
#
# The subroutine header references are formula number and page number in
# Meeus 1998. Everything in this file is from Chapter 7, "Julian Day"

# Probably will add Chapter 10, "Dynamical Time and Universal Time" to this
# module as well because we are usually going from Gregorian and UT to JD and
# TD (see below) in one go, and likewise from JD in TD to Gregorian in UT.
# (Although in the worked examples that Meeus gives that form the basis of much
# of our testing code, Meeus gives TD data to begin with.)

=begin comment
Meeus does not distinguish between TDT/TT and TDB because they differ
from one another by at most 1.7 ms, and refers to them jointly as TD.
This TD (Dynamical Time, but with the French acronym ordering) is to
be understood as a direct historical continuation of Ephemeris Time.
The difference TD - UT is referred to as ∆T.  Meeus's Table 10.A gives
the value for the *beginning* of the even-numbered years from 1620 to 2010,
so interpolation should be used at other dates.

Now here pymeeus lets me down, ignoring the table of historical data and
instead choosing to use NASA's polynomials for *all* ∆T values before 1972
and in the future. My plan is to use these to generate tables which I can
compare to the best published tables I can find, to judge for myself how
these polynomials compare to a purely table-driven approach. If they are
very good, then they represent a lossless compression of the actual table
data, which means they're worth using.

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


Currently ∆T ~ 69 s (and has been since 2017). At time of publication, Meeus
gave an estimate for ∆T in 2015 of 80 s, far too high (I do not know if this
dates to 1998 or all the way back to 1st edition 1991 and was not updated).
My plan is to throw an error for attempts to look up ∆T very many years in
the future and just stick to TD only for dealing with future events.

=end comment


my constant %DELTA-TEE-BEFORE-TAI := Hash[Real].new:
        1620 => 121,
        1622 => 112,
        1624 => 103,
        1626 =>  95,
#       ...
        1948 => -5.5,
        1950 => -5.5,
        1952 => -5.5,
        1954 => -5.5;

my constant %DELTA-TEE-SINCE-TAI := Hash[Real].new:
        1956 => 31.4,
        1958 => 32.2,
        1960 => 33.1,
        1962 => 34.0,
        1964 => 35.0,
        1966 => 36.5,
        1968 => 38.3,
        1970 => 40.2,
        1972 => 42.2,
        1974 => 44.5,
        1976 => 55,
        1978 => 55,
        1980 => 55,
        1982 => 55,
        1984 => 55,
        1986 => 55,
        1988 => 55,
        1990 => 55,
        1992 => 55,
        1994 => 55,
        1996 => 55,
        1998 => 55,
        2000 => 55,
        2002 => 55,
        2004 => 55,
        2006 => 55,
        2008 => 55,
        2010 => 66.1;


sub delta-tee($jd) {
#       XXX
}






=begin comment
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

=end comment

#my  constant DEBUG := ? %*ENV<DEBUG>;
my  constant YEARLEN  :=     365.25;
my  constant MONTHLEN :=      30.6001;
our constant J2000    := 2451545.0;

#| 7.1  (p 61)  probably want to subtract J2000 from this too, but let's see how
#| often Meeus actually uses it, and how. So far it's mostly jc().
#|
#| This implementation assumes that the args fed to it are Gregorian TT
#| (which is usually the case for Meeus's examples)
#| TODO add two named arguments indicating whether provided positional args are:
#|      1.) whether args have been corrected from UT to TT Bool :$u = False
#|      2.) julian or gregorian calendar Bool :$j = False
#| we'll need to implement delta-T in order to implement :u
#|
#| The constant 578140 corresponds (by the arithmetic used) to a day in the gap
#| between 1582-10-04 and 1582-10-15.
#| NEVER use div on non-int args
sub jd( Int  $year is copy, Int  $month is copy = 1, Real $day    = 1,
        Real $hour = 0,     Real $minute = 0,        Real $second = 0
--> Real ) is export {
        if $year < -4712 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        if $month < 3 { $year--; $month += 12 }
        my Bool $j = $year*YEARLEN + $month*MONTHLEN + $day < 578140;
        sub non-greg-leaps { do with $^y div 100 { 2 - $_ + $_ div 4 } }

          ( YEARLEN * ($year  + 4716)).floor
        + (MONTHLEN * ($month +    1)).floor
        +              $day
        + ((($second/60) + $minute)/60 + $hour)/24
        + ( $j ?? 0 !! non-greg-leaps($year) )
        - 1524.5
}

#|[ Instead of defining redundant jmil() and jmyr() subs here, the plan
    is to supply an arg of jc()/10 for jmil and jc()/100 for jmyr
    or EVEN BETTER, divide by 10 or 100 inside the odd function that requires
    it, right at the beginning for visibility
]

#| Julian centuries since (or before if negative) J2000.0
#| This implementation assumes that the args fed to it are Gregorian TT
#| (which is usually the case for Meeus's examples)
#| TODO add two named arguments indicating whether provided positional args are:
#|      1.) whether args are already in TT Bool :$d = False (UT is assumed otherwise)
#|      2.) julian or gregorian calendar Bool :$j = False (Gregorian otherwise)
#| we'll need to implement delta-T in order to implement :u
sub jc( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0 ) is export {
        ( jd( $y, $mo, $d, $h, $m, $s ) - J2000 ) / 36525
}
#= for publication, need to implement this in terms of Raku built-ins XXX

#| backconversion from JD to Roman date (p 63)
#|      I've reassigned some of Meeus's letters more mnemonically:
#|      B, C, & E are now respectively $J, $Y, & $M
#|      I didn't name A ($J - 1524) nor D (($Y * YEARLEN).floor)
#|      Meeus didn't assign a letter to B - D, which I've named $doy
#|      NEVER use div with non-integer arguments; that Raku allows this is a bug.
our sub roman-date( Real $jd is copy --> List ) {
        if $jd < 0 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        my $DF; ($jd, $DF) = do with $jd + 0.5 { .floor, $_ % 1 }
        sub non-greg-leaps {
                do with (($^jd - 1867216.25) / 36524.25).floor {
                        1 + $_ - $_ div 4
                }
        }
        my $J   =  $jd  + 1524 + ($jd < 2299161 ?? 0 !! non-greg-leaps($jd));
        my $Y   = (($J  - 122.1) /  YEARLEN).floor;     #= div won't work here
        my $doy =   $J  -    ($Y *  YEARLEN).floor;
        my $M   = ($doy          / MONTHLEN).floor;     #= div won't work here
        my $d   =  $doy -    ($M * MONTHLEN).floor + $DF;
        my $m   =   $M  - ($M < 14 ??    1 !!   13);
        my $y   =   $Y  - ($m >  2 ?? 4716 !! 4715);
        $y, $m, $d;
}

#| day of week (p 65)
our sub day-of-week( Real $jd --> Int ) {
        my $jf = $jd.floor;
        $jf += ($jd - $jf < 0.5) ?? 1 !! 2;
        $jf % 7
}

# vi: expandtab shiftwidth=8
