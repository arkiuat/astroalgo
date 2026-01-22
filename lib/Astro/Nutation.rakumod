unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;
use Math::Horner;

# the following functions are used in the most precise determination of nutation,
# which has over sixty terms for each of nutation in longitude and nutation in
# obliquity (ch 22, pp 144-145)

sub moon-sun-mean-elongation( $jc) {
        polynomial-on-jc( $jc, horner-cubic(
                                        297.85036,
                                     445267.111480,
                                         -0.0019142,
                                          1/189474
                               )
        );
}

# vi: expandtab shiftwidth=8

