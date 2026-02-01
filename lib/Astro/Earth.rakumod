unit module Astro::Earth:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

# eccentricity of Earth's orbit: this formula is taken from https://pymeeus.readthedocs.io/
# specifically Moon.html#Moon.geocentric_ecliptical_pos and so far I have not
# found its equivalent in Meeus's book, but will keep looking
#        E = 1.0 + (-0.002516 - 0.0000074 * t) * t
#        E2 = E * E

our sub eccentricity( $jc ) {
        1 + &(horner-linear( -0.002516, -0.0000074 ))($jc)
}
