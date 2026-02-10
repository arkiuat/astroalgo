unit module Astro::Time:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Horner;               #= for delta-tee
use Date::Calendar::Julian;     #= for JDE before 1582

# JD routines -- NOT FOR PUBLICATION
# (the delta-tee routines are fine to publish though)
# just for comparison, as Raku already implements these for us
# for publication, need to implement all of these in terms of Raku built-ins
# (when you rip out the stuff that's in here, copy any of it
# worth saving to the Rktjd project)

# The jd() sub defined below is agnostic to timescale; it may be
# applied to Gregorian datetimes in either UT or TD, although
# the IAU recommends that JD representation be used only for TD
# and not UT, so the conversion to TD should be done before
# calling jd(). (jde() does this.)

# The subroutine header references are formula number and page number in
# Meeus 1998. Everything in this file is from Chapter 7, "Julian Day"

# Probably will add Chapter 10, "Dynamical Time and Universal Time" to this
# module as well because we are usually going from Gregorian and UT to JD
# and TD (see below) in one go, and likewise from JD in TD to Gregorian in
# UT. (Although in the worked examples that Meeus gives that form the basis
# of much of our testing code, Meeus gives TD data to begin with.)

#my  constant DEBUG := ? %*ENV<DEBUG>;

#|[
#| In order to work Meeus's BCE examples, we're going to have to
#| implement the polynomial approximations anyway.
#| source: https://eclipse.gsfc.nasa.gov/LEcat5/deltatpoly.html
#| These divide intervals specified as
#|      * before -500 (501 BCE) quadratic
#|      * -500 to +500          degree-6
#|      *  500 to 1600          degree-6
#|      * 1600 to 1700          cubic
#|      * 1700 to 1800          quartic
#|      * 1800 to 1860          degree-7
#|      * 1860 to 1900          quintic
#|      * 1900 to 1920          quartic
#|      * 1920 to 1941          cubic
#|      * 1941 to 1961          cubic
#|      * 1961 to 1986          cubic
#|      * 1986 to 2005          quintic
#|      * 2005 to 2050          quadratic
#|      * 2050 to 2150          quadratic
#|      * after 2150            quadratic
]

#| In the Horner polynomials, the first argument is the argument
#| of the polynomial, and subsequent args are the coefficients
#| in order from the constant coefficient to the coefficient of
#| the highest-degree term.
#| The sub is called like this: delta-tee($year+($month-0.5)/12)
sub delta-tee( Real $ym) {
        do given $ym {
                when $_ < -500 {
                       hquadratic(($ym-1820)/100, 20, 0, 32 )
                }
                when -500 <= $_ <  500 {
                        h6polynom( $ym/100,
                                 10583.6,
                                 -1014.41,
                                    33.78311,
                                    -5.952053,
                                    -0.1798452,
                                     0.022174192,
                                     0.0090316521
                        )
                }
                when  500 <= $_ < 1600 {
                }
                when 1600 <= $_ < 1700 {
                }
                when 1700 <= $_ < 1800 {
                }
                when 1800 <= $_ < 1860 {
                }
                when 1860 <= $_ < 1900 {
                }
                when 1900 <= $_ < 1920 {
                }
                when 1920 <= $_ < 1941 {
                }
                when 1941 <= $_ < 1961 {
                }
                when 1961 <= $_ < 1986 {
                }
                when 1986 <= $_ < 2005 {
                }
                when 2005 <= $_ < 2050 {
                }
                when 2050 <= $_ < 2150 {
                }
                when 2150 <= $_ {
                }
        }
}

=begin comment
#|[ Three-point interpolation doesn't really make sense for
#| delta-tee, because the slope changes direction at random
#| intervals. A simpler "interpolation" between two points would
#| make sense though.
]
#| $ce-year is year + ((month - 0.5)/12)
#| returns fraction of a day, not seconds (for now: will rethink this)
sub delta-tee-interpolate( Real $ce-year) {
#       state %DELTA-T;
#       for %?RESOURCES<historic_deltat>.lines {
#               next if /^\s/;
#               my ($fracyear, $delta) = .words[0, 1];
#               %DELTA-T<$fracyear> = $delta
#       }
        my $m = $ce-year.floor + 0.5;
        my $delta0 = %DELTA-T{$m};
        my $delta1;
        given $ce-year {
                when $_ < $m {
                        $delta1 = %DELTA-T<$m - 0.5>;
                        return $delta0 + ($delta1 - $delta0) * ($m - $_)
                }
                when $_ == $m {
                        return $delta0/(60*60*24)
                }
                when $_ < $m {
                        $delta1 = %DELTA-T<$m + 0.5>;
                        return $delta1 + ($delta0 - $delta1) * ($_ - $m)
                }
        }
}
=end comment


#constant J2000 is export := 2451545.0;
   constant J2000    := 2451545.0;
my constant YEARLEN  :=     365.25;
my constant MONTHLEN :=      30.6001;

#| 7.1  (p 61)  probably want to subtract J2000 from this too, but let's see
#| how often Meeus actually uses it, and how. So far it's mostly jc().
#|
#| This implementation assumes that the args fed to it are Gregorian TT
#| (which is usually the case for Meeus's examples)
#| TODO add two named arguments indicating whether provided positional args
#| are:
#|      1.) whether args have been corrected from UT to TT Bool :$u = False
#|      2.) julian or gregorian calendar Bool :$j = False
#| we'll need to implement delta-T in order to implement :u
#|
#| The constant 578140 corresponds (by the arithmetic used) to a day in the
#| gap between 1582-10-04 and 1582-10-15.
#| NEVER use div on non-int args
sub jd( Int  $year is copy, Int  $month is copy = 1, Real $day    = 1,
        Bool :$j = False    #= date args are Julian calendar (not Gregorian)
--> Real ) is export {
        if $year < -4712 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        sub non-greg-leaps { do with $^y div 100 { 2 - $_ + $_ div 4 } }
        if $month < 3 { $year--; $month += 12 }

          ( YEARLEN * ($year  + 4716)).floor
        + (MONTHLEN * ($month +    1)).floor
        +              $day
        + ( $j ?? 0 !! non-greg-leaps($year) )
        - 1524.5
}

# OKAY I'M MAKING A DESIGN DECISION HERE (need to do same for roman-date)
# Since Meeus's version of jd() already has an internal boolean
# fork between Julian and Gregorian calendars, I'm going to move
# the date-specific logic from jd() to jde() and provide jd()
# with the :j flag described below.
#
# jde() will continue to handle the :u flag.
# jd() will remain timescale agnostic, but able to handle either calendar,
# while jde() will be able to handle both TT and UT inputs,
# but will impose Meeus's Rome-centric decision about when to apply which
# calendar.
# HOWEVER: jde() does accept a :j flag, which it just passes
# through to $jde. However, for jde() this flag has no default
# value, and the flag provided to jde() is computed based on
# before or after October 1582.


#| sub jde always returns the JD in TT (AKA TD, TDT, ET), never UT.
#| However, the way it interprets the intaken args is controlled by flags
#| :u and :j. Because there is no default for :$j, we use the term "Roman"
#| to refer to Julian-calendar-before-1582-and-Gregorian-after-1582 (which
#| is the default imposed in the absence of any explicit :!j or :j).
#| The four typical calls are:
#|   no flags           Roman UT (the default, same as :u ),
#|     :!j              Gregorian UT (same as      :!j :u ),
#|      :j              Julian calendar UT (same as :j :u ),
#|     :!u              Roman TT (AKA TD, TDT, ET) as in Meeus's examples
#| More unusual calls:
#|     :!j :!u          Gregorian TT (unusual, forces Greg < 1582)
#|      :j :!u          Julian-calendar TT (highly unusual)
sub jde( Int $year = 1,  Int $month = 1,   Real $day is copy = 1,
         Real $hour = 0, Real $minute = 0, Real $second = 0,
         Bool :$u = True,       #= date args are UT (not TD)
         Bool :$j is copy       #= optional, no default
--> Real) is export {
        $day += ((($second/60) + $minute)/60 + $hour)/24;
        $j //= $year*YEARLEN + $month*MONTHLEN + $day < 578140;
        jd($year, $month, $day, :$j)
#       jd($year, $month, $day, :$j)   +    ( $u ??
#               delta-tee($year+($month-0.5)/12) !! 0 );
}

#|[ Instead of defining redundant jmil() and jmyr() subs here, the plan
    is to supply an arg of jc()/10 for jmil and jc()/100 for jmyr
    or EVEN BETTER, divide by 10 or 100 inside the odd function that
    requires it, right at the beginning for visibility
]

#| I would like to deprecate this function, because all the subs
#| that require their arg in this form should fix it themselves,
#| but now that means adding the one-line snippet
#|      my $T = ( $jde - J2000 ) / 36525;
#| as the first line of *most* of the subs in Astro::Moon, and
#| there will be a lot of more of these in time, I'm sure. It
#| would also be contrary to the expectations of users coming to
#| examine the code. (And if we don't do this, then we don't
#| need to export J2000 outside of Astro::Time.)
#| I still think this is a silly function. But it's an
#| established convention.
#|
#| MIGHT WANT TO RENAME THIS TO jc2k OR SOMETHING THOUGH!
#|
#| Julian centuries since (or before if negative) J2000.0
#| jc() accepts a :u flag (which defaults to True) which it just passes
#| through to jde(), called internally. (jde() also imposes Julian
#| calendar before, and Gregorian calendar after, October 1582.
#| think about providing a passed-thru :j flag!)
#| For TT Gregorian (which is usually the case for Meeus's examples),
#| call with :!u
sub jc( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0,
        Bool :$u = True,
        Bool :$j = False
--> Real ) is export {
        do with jde($y, $mo, $d+((($s/60) + $m)/60 + $h)/24, :$u) {
                ( $_ - J2000) / 36525
        }
}

#| backconversion from JD to Roman date (p 63)
#|      I've reassigned some of Meeus's letters more mnemonically:
#|      B, C, & E are now respectively $J, $Y, & $M
#|      I didn't name A ($J - 1524) nor D (($Y * YEARLEN).floor)
#|      Meeus didn't assign a letter to B - D, which I've named $doy
#|      NEVER use div with non-integer arguments; that Raku allows this is a
#|      bug. (There's a new module that fixes this though!)
our sub roman-date( Real $jd is copy --> List ) is export {
        if $jd < 0 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        my $DF; ($jd, $DF) = do with $jd + 0.5 { .floor, $_ % 1 }
        sub non-greg-leaps {
                do with (($^jd - 1867216.25) / 36524.25).floor {
                        1 + $_ - $_ div 4
                }
        }
        my $J = $jd + 1524 + ($jd < 2299161 ?? 0 !! non-greg-leaps($jd));
        my $Y   = (($J  - 122.1) /  YEARLEN).floor;   #= div won't work here
        my $doy =   $J  -    ($Y *  YEARLEN).floor;
        my $M   = ($doy          / MONTHLEN).floor;   #= div won't work here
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
