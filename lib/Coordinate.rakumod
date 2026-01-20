unit module Coordinate:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;
# Transformation of Coordinates, chapter 13
# subroutine header references are formula number and page number in Meeus 1998

my Math::Angle \ε .= new: 0;            # obliquity (equatorial/ecliptic)

my Math::Angle \φ .= new: 0;           # observer's geographic latitudeg
my Math::Angle \L .= new: 0;           # observer's geographic longitude
my Math::Angle \θ0 .= new: 0;           # local sidereal time at prime meridian

my Math::Angle \θ .= new: 0;            # local sidereal time

# these are dependent on local time and observer's location
has Math::Angle \H .= new: 0;           # local hour angle, measured westward from south
has Math::Angle \h .= new: 0;           # altitude
has Math::Angle \A .= new: 0;           # azimuth, measured westward from south like hour angle


#| the coordinates in this class are independent of particular location of observer
class ObjCoordinate {
        has Str $equinox-standard = 'J';        # probably enum J and B?
        has Rat $equinox-date = 2000.0;         # change this when correcting for precession & proper motion
        has Math::Angle $.α;            # right ascension
        has Math::Angle $.δ;            # declination
        has Math::Angle $.λ;            # ecliptic longitude
        has Math::Angle $.β;            # ecliptic latitude
        has Math::Angle $.l;            # galactic longitude
        has Math::Angle $.b;            # galactic latitude

        submethod TWEAK {
                # what we want this to do is to accept any valid pair of coordinates from among
                # the three possibilities (RA-decl, ecliptic, galactic) and cache those. When one
                # of the other two possibilities are requested for the first time, they will be
                # computed at that time and cached. Subsequent requests will be filled from the
                # cache.
        }

        #| call as .hour-angle(θ)  or as .hour-angle($theta0 - $L)
        method hour-angle( Math::Angle \θ ) { θ - self.α }




}



# vi: expandtab shiftwidth=8
