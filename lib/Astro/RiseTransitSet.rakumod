unit module Astro::RiseTransitSet:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Astro::Time;
#use Math::Horner;

# WORKING NOTE: load with Astro/Time.rakumod because we'll be calling (and maybe
# modifying) Astro::Time.sidereal-greenwich-apparent at the very least.

# Ch 15,  Rising, Transit, and Setting (Meeus 1998)
# For rising and setting, we want to set the altitude to zero and find when that
# happens. However, because of atmospheric refraction, we instead set the altitude
# to %h0<Object>, which corresponds to the theoretical altitude at which the
# refracted visual altitude is zero.

#| We start with a hash of three h0 values keyed as <Moon Sun Other>
#| where "other" serves for stars and planets
my %h0;
%h0<Other Sun Moon> = (-0.5667, -0.8333, +0.125).map({ Math::Angle.new(:deg( $_ )) });
#= If lunar parallax is known, make the following correction:
#=      %h0<Moon> = Math::Angle.new(:deg( 0.7275 * $lunar-parallax - 0.34/60 ));
#= Finding the parallax is discussed in Ch 40, pp 279-282

=begin comment
The hour-angle of the object at 0h UT is the difference (subtraction)
      local sidereal time at 0h UT at our site
    - RA of the object,
or as Meeus prefers to put it:
      sidereal time at 0h UT at Greenwich
    - geographic longitude at our site
    - RA of object

but the way Meeus prefers to go about things is to start with the following items:
0. the date of interest D
1. apparent sidereal time $theta0 at 0h UT at Greenwich
2. for the three dates D-1, D, and D+1, both the RA and decl of the object at 0h ET

NOTE that we want GAST for UT 0 and not ET, but we want RA & decl for ET 0, not UT.
=end comment

sub rise-transit-set( Str         $obj,     #= one of qw<Other Sun Moon>
                      Int         $D,       #= date of interest (fixed to 0h UT, so add 0.5)
                      Math::Angle $phi,     #= geographic latitude of site
                      Math::Angle $RA0,     #= right ascension of object on $D-1 at 0h ET
                      Math::Angle $decl0,   #= declination     of object on $D-1 at 0h ET
                      Math::Angle $RA1,     #= right ascension of object on $D   at 0h ET
                      Math::Angle $decl1,   #= declination     of object on $D   at 0h ET
                      Math::Angle $RA2,     #= right ascension of object on $D+1 at 0h ET
                      Math::Angle $decl2,   #= declination     of object on $D+1 at 0h ET
--> List ) is export(:test) {
        my $h0 = %h0<$obj>;
        my $H0;
        with $phi.cos * $decl1.cos {
                fail "$obj neither rises nor sets on $D" unless -1 < $_ < 1;
                $H0 = Math::Angle.new(:rad(
                        arccos( ($h0.sin - $phi.sin * $decl1.sin) / $_ )
                ));
        }
        my Math::Angle $theta0;  #= Greenwich apparent sidereal time at 0h UT on $D

        # first problem: I've set up the above for an integer JD representation of $D
        # but Astro::Time.sidereal-greenwich-apparent takes roman date components
        # because that's the way Meeus likes it.
        # SO:
        # either we go back and rewrite those in terms of JD and/or JDE
        # or we rewrite the above to start with roman date components and call jc2k
        # on them with appropriate values for the :u and :j flags.
}


sub xxx( ) is export(:test) {
}

# vi: expandtab shiftwidth=8
