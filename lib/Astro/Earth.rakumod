unit module Astro::Earth:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

# eccentricity of Earth's orbit, ch 47 (position of the Moon), p 338, formula 47.6
# checked against pymeeus

# E, formula 47.6
our sub eccentricity( $jc ) {
        &(horner-quadratic( 1, -0.002516, -0.0000074 ))($jc)
}
