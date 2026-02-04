unit module Astro::Time:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Date::Calendar::Julian; #= only needed for backconversion from JD before 1582
# JD routines -- NOT FOR PUBLICATION
# just for comparison, as Raku already implements these for us
#
# The subroutine header references are formula number and page number in
# Meeus 1998. Everything in this file is from Chapter 7, "Julian Day"
#
# Probably will add Chapter 10, "Dynamical Time and Universal Time"
# to this module as well (in which case it might get renamed) because we are
# usually going from Gregorian and UT to JD and TD (see below) in one go, and
# likewise from JD in TD to Gregorian in UT. (Although in the worked examples that
# Meeus gives that form the basis of much of our testing code, Meeus gives TD data
# to begin with.)
#
# The jd() sub defined below is agnostic to timescale; after adding a delta-tee
# function we can define a jde() that will convert from UT to TD before applying jd().

=begin comment
Meeus makes the following distinction:
JD is the UT1 count in natural (variable-length) nycthemera
JDE is the TD count in fixed nycthemera of exactly 86400 s (SI) each
(Meeus uses TD to stand in for both TT and TDB, not distinguishing these two.)
(So expressions in Julian centuries will correspond to JDE, not JD.)
JDE stands for "Julian day - Ephemeris", as in Ephemeris Time, which
is what we used to call TT. For the difference between UT1 and TT,
∆T tables need consulting: currently ∆T ~ 69 s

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
  make any use of this stipulation).

* per p. 59 of the book, no dates are ever recorded as 1582-10-05 nor
  1582-10-14, nor any of the days between the two. Ephemerides that
  cover the 16th c. CE are expected to normalize accordingly. (And
  this means that while we use 1582-10-08T12 below, we could just as
  easily have used any date within this range.)
* In the year argument, use 0 for 1 BCE, use -1 for 2 BCE, etc.

=end comment

#my  constant DEBUG := ? %*ENV<DEBUG>;
my  constant YEARLEN  :=  365.25;
my  constant MONTHLEN :=   30.6001; #= need 30.6001 not 30.6 because used in backconversion too
our constant J2000 := 2451545.0;

#| 7.1  (p 61)  probably want to subtract J2000 from this too, but let's see how
#| often Meeus actually uses it, and how. So far it's mostly jc().
#| The constant 578140 corresponds (by the arithmetic used) to a day in the gap
#| between 1582-10-04 and 1582-10-15.
sub jd( Int  $year is copy, Int  $month is copy = 1, Real $day = 1,
        Real $hour = 0,     Real $minute = 0,        Real $second = 0
--> Real ) is export {
        if $year < -4712 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        if $month < 3 {
                $year--;
                $month += 12;
        }
        my $gregorian-adjustment =
                $year*YEARLEN + $month*MONTHLEN + $day < 578140
             ?? 0
             !! do with ($year/100).floor { 2 - $_ + ($_/4).floor };

          ( YEARLEN * ($year  + 4716)).floor
        + (MONTHLEN * ($month +    1)).floor
        +              $day
        + ((($second/60) + $minute)/60 + $hour)/24
        + $gregorian-adjustment
        - 1524.5
}

#| backconversion from JD to Roman date (p 63)
#|      I've given names to some of Meeus's uninformative plain capital letters:
#|      B, C, & E are respectively $jd2, $rawyear, & $rawmonth
#|      I didn't name A ($jd2 - 1524) nor D (($rawyear * YEARLEN).floor)
#|      Meeus didn't assign a letter to B - D, which I've named $rawdoy
our sub roman-date( Real $jd is copy --> List ) {
        if $jd < 0 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        my ($dayfrac, $d, $mo, $y);
        ($jd, $dayfrac) = do with $jd + 0.5 { .floor, $_ % 1 }
        my $gregorian-adjustment = do with (($jd - 1867216.25) / 36524.25).floor {
                1 + $_ - ($_/4).floor
        };
        with $jd + 1524 + ($jd < 2299161 ?? 0 !! $gregorian-adjustment) -> $jd2 {
                my $rawyear  = (($jd2-122.1) /  YEARLEN).floor;
                my  $rawdoy   =    $jd2 - ($rawyear * YEARLEN).floor;
                my $rawmonth = (  $rawdoy    / MONTHLEN).floor;
                $d           =  $rawdoy - ($rawmonth * MONTHLEN).floor + $dayfrac;
                $mo = $rawmonth - ($rawmonth < 14 ??    1 !!   13);
                $y  = $rawyear  - ($mo       >  2 ?? 4716 !! 4715);
        }
        $y, $mo, $d;
}

#| Julian centuries since (or before if negative) J2000.0
#| This implementation assumes that the args fed to it are Gregorian TT
#| (which is usually the case for Meeus's examples)
#| TODO: add two named arguments indicating whether provided positional args are:
#|      1.) julian or gregorian calendar Bool :$j = False
#|      2.) whether args have been corrected from UT to TT Bool :$u = False
#| we'll need to implement delta-T in order to implement :u
sub jc( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0 ) is export {
        ( jd( $y, $mo, $d, $h, $m, $s ) - J2000 ) / 36525
}
#= for publication, need to implement this in terms of Raku built-ins XXX

# Instead of defining redundant jmil() and jmyr() subs here, the plan
# is to supply an arg of jc()/10 for jmil and jc()/100 for jmyr
# or EVEN BETTER, divide by 10 or 100 inside the odd function that requires it,
# right at the beginning for visibility

#| day of week (p 65)
our sub day-of-week( Real $jd --> Int ) {
        my $jf = $jd.floor;
        $jf += ($jd - $jf < 0.5) ?? 1 !! 2;
        $jf % 7
}

# vi: expandtab shiftwidth=8
