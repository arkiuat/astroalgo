unit module Astro::Sun:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;
use Math::Horner;

# used to obtain equation of time
sub sun-mean-longitude( $jc ) is export {
        polynomial-on-jc( $jc, horner-quintic(
                                        280.4664567,
                                     360007.6982779,
                                          0.03032028,
                                          1/  49931,
                                         -1/  15300,
                                         -1/2000000
                               )
        );
}

# vi: expandtab shiftwidth=8
