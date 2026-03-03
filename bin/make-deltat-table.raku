#!/usr/bin/env raku
use Astro::Time;
# mv this to /bin when done working on it

# TODOs

# 5. Remember that the main point for this diversion into
#    fine-tuning deltatee is to fix a bug in sub roman-date()

# 6. Excise all Jirkaj data from your delta-tee tables. The
#    useful thing you learned from that exercise is to state
#    deltaT in multiples of no less than 60 seconds when the
#    precision doesn't warrant otherwise. Before about 500 CE
#    (according to Jirkaj, the dT then was 1h35m) it should be
#    multiples of 3600 seconds, but the check the date when this
#    90-minute threshold is crossed against the NASA polynomials.
#    (I just noticed that Sauter agrees with Jirkaj in placing
#    the 5400-s threshhold at around 500 CE, and the 90-s
#    threshhold happens to be conveniently located around 1615.)

# 7. Next, we'll want a parallel hash keyed by the JD equivalent
#    to the Rat roman-year key discussed above. Note that these
#    are all UT JDs, but delta-tee is small enough compared to
#    the interpolation gaps that we can pretend that JD = JDE.
#    (Sauter and the Observtory
#    quarterlies already provide JDEs; we probably want to take a
#    look at the comparison before discarding them.

# 8. Finally we *might* want two arrays of ranges with the
#    value of each array entry being a list of keys available
#    within that range so that we don't need to sort *all* the
#    keys everytime we look something up. But that's for later.

my $pre = 'resources/sources/';
my $monthly    = $pre ~ 'deltat.data';                # +1973 to +2026 O
my $semiannual = $pre ~ 'historic_deltat.data';       # +1657 to +1984 O
my $quarterly  = $pre ~ 'deltat.preds';               # +2022 to +2033 O
my $sauter     = $pre ~ 'deltat-sauter.source';       # -0999 to +2999 S
#my $jirkaj     = $pre ~ 'deltat-jirkaj.source';       # -2000 to +2019 J

# us naval Observatory, Sauter, Jirkaj, jdE
enum Source <Obs Sau Jde Jd2>;
#enum Source <Obs Sau Jir Jde Jd2>;

my %d;          #= sort keys on .Rat: %d.keys.sort({.Rat})

# we need to load semiannual & quarterly *before* monthly,
# so the monthly values can override those where they overlap

for $quarterly.IO.lines[1..*].map({[ .words ]}) {
        %d{.[1].Rat}{Obs, Jde} = .[2], .[0] + 2400_000.5;
}
for $semiannual.IO.lines[2..*].map({[ .words ]}) {
        %d{.[0].Rat}{Obs} = .[1];
        given .[0] {
                when $_ %% 1 {
                        %d{.[0].Rat}{Jd2} = jde(.[0].Int, 1, :!u)
                }
                default {
                        %d{.[0].Rat}{Jd2} = jde(.[0].Int, 7, :!u)
                }
        }
}
# check to see if JD matches Sauter's where they overlap

for $monthly.IO.lines.map({[ .words ]}) {
        %d{(.[0] + (.[1] - 1)/12).round(0.01).Rat}{Obs, Jd2}
        = .[3], jde(.[0].Int, .[1].Int, :!u);
}
# check to see if JD matches Sauter's where they overlap

for $sauter.IO.lines.map({[ .words ]}) {
        %d{.[0].Rat}{Sau, Jde} = .[1], .[2];
}
# check to see if these JDs conflict with those generated for
# $semiannual and $monthly

# print out neat table of all
for %d.keys.sort({.Rat}) -> $k {
        my $r = '% 8.2f'.sprintf: $k;
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Jde> // %d{$k}<Jd2> { '% 11.1f'.sprintf: $_ }
                             else { '% 11s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Obs> { '% 9.4f'.sprintf: $_ }
                             else { '% 9s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Sau> { '% 10.2f'.sprintf: $_ }
                             else { '% 10s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        print $r.trim-trailing, "\n";
}

# for example:
#                 say $_, "\t", %d{$_} for 2020.0, 2020.25 ... 2028
#                 say $_, "\t", %d{$_} for 1970.5 ... 1975.5

# vi: expandtab shiftwidth=8

=begin comment
# these are given with only 1-minute precision, not 1-second:
# completely useless in 20th and 21st c, but useful for comparison
# at very remote dates (except that they're all just second-hand
# results from Meeus's old-school polynomials)
for $jirkaj.IO.lines[6..*].map({[ .words ]}) {
        my $year = .[1] eq 'BC' ?? 1 - .[0] !! .[0].Int;
        my ($hr, $min) = .[2].split(':');
        %d{$year}{Jir} = $hr.Int * 3600 + $min.Int * 60
}

#| filter out redundant jirkaj-only entries and add JDs
#| XXX THIS IS DEFINITELY NOT WORKING CORRECTLY YET
my @jironly = %d.keys.grep({
        %d{$_}<Jir>.defined and %d{$_}<Sau Obs>.none.defined
});
my %dupjir = @jironly.classify({ %d{$_}<Jir> });
my %seen;
for @jironly.sort({.Rat}) -> $base {
        next if %seen{$base};
        %seen{$base}++;
        my @years; @years.push: $base;
        my $y = $base;
        while ++$y (elem) %dupjir{%d{$base}<Jir>} {
                %seen{$y}++;
                @years.push: $y;
        }
        with @years[floor @years.elems/2] -> $keep {
                for @years.grep(* != $keep) {
                        %d{$_}:delete
                }
                %d{$keep}<Jd2> = jde($keep.Int, 1, :!u)
        }
}

# print out neat table of all           OLD VERSION, INCLUDES JIRKAJ
for %d.keys.sort({.Rat}) -> $k {
        my $r = '% 8.2f'.sprintf: $k;
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Jde> // %d{$k}<Jd2> { '% 11.1f'.sprintf: $_ }
                             else { '% 11s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Obs> { '% 9.4f'.sprintf: $_ }
                             else { '% 9s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        $r ~= do with %d{$k}<Sau> { '% 10.2f'.sprintf: $_ }
                             else { '% 10s'.sprintf: '' };
        $r ~~ s:g{(\.'0'+)$} = $0.trans('.0' => '  ');
        $r ~~ s:g{<?after \.\d*> ('0'+)$} = $0.trans('0' => ' ');

        unless 1656 < $k < 2039 {
                $r ~= do with %d{$k}<Jir> { '% 7d'.sprintf: $_ }
        }
        print $r.trim-trailing, "\n";
}

=end comment

# 1. build a hash, with keys of form Int + any of the following:
#    .0, .5, .25, .75, .08, .17, .33, .42, .58, .67, .83, .92
#    These represent Roman years with a fractional part, and are
#    sorted on ({.Rat}). Also use .Rat on intake to prevent
#    trailing zeros on the stringified keys.
#    DONE

# 2. Most of the keys can be used directly (once .Rat is
#    applied). For the monthlies, the intake formula is
#       $key = ($year + ($month - 1)/12).round(0.01).Rat
#    DONE

# 3. Each value has two components, a source tag and a delta-tee.
#    Source tags are O, J, S. Where O values overlap (there are
#    three different O tables), we discard quarterlies and
#    semiannuals in favor of monthlies. (That is, ingest the
#    quarterlies and semiannuals first, and then overwrite any
#    collisions with the monthly values.)
#       monthlies overlap quarterlies 2022-2026
#       monthlies overlap semiannuals 1973-1984
#   DONE                                ...and check this shit out:
#                 say $_, "\t", %d{$_} for 2020.0, 2020.25 ... 2028
#                 say $_, "\t", %d{$_} for 1970.5 ... 1975.5

# 4. The result is a hash of hashes, the outer hash keyed on Rat
#    roman year, and the inner hashes keyed on <O J S>. The
#    values in the inner hashes are delta-tees.
#    DONE

# 5. Next write out the HoH table in neat Raku code, using sprintf,
#    because that will make step 6 a lot easier (figuring out where
#    precomputed JDEs are missing and can be generated without
#    checking against the value that we're overwriting).
#    DONE

=begin comment

-2000-1609                    s0   j0
 1610-1656                    s1   j1
 1657-1800              h0    s2   j2
 1801-1949              h1    s3   j3
 1950-1972              h2    s4   j4
 1973-1983    m1        h3    s5   j5
 1984-2019    m2              s6   j6
 2020-2026    m3                   j7
 2027-2033          q              j8

###### data-based: two tables
SEMIANNUAL TABLE 1657-1972
                        semiannual       annual
1950-1972                h2    s4             j4
1657-1949                h0              s3   j3

MONTHLY TABLE 1973-2026
             monthly    semiannual       annual
2020-2026    m3                               j7
1984-2019    m2                s4             j6
1973-1983    m1          h3    s4             j5

###### polynomial-based: three tables

QUARTERLY TABLE 2026-2033 predictions & polynomials only
           quarterly            annual
2027-2033   q                     j5

ANNUAL TABLE -2000-1656
           annual   decennial   centurial
 1610-1656   j1         s1
-2000-1609   j0                     s0

ANNUAL TABLE 2033-3000 Jirkaj only (j9)




Work shown below:

We have six different frequencies to compare.

These work out to four frequencies total, because the centurial
frequency of @s0 is overlapped by @j's annual frequency for its
entire range, and the quarterlies are predictions only and so
don't really count except that they're probably slightly better
than the available polynomial models.

annual:        -2000-1600 j,            + s0 centurial
annual:         1610-1656 j,            + s1 decennial
semiannual:     1657-1949 h,            + j & s3 annual
semiannual:     1950-1972 h & s4,       + j annual
monthly:        1973-1984 m, + h & s4 semiannual, j annual
monthly:        1985-2019 m, + s4 semiannual & j annual
monthly:        2020-2022 m
monthly:        2023-2026 m + q quarterly
quarterly:      2026-2033 q

Coverages in descending order of density:
based on actual data: monthly & semiannual
1973-1984 monthly, + two semiannual, one annual
1985-2019 monthly, + semiannual & annual
2023-2026 monthly, + quarterly (predictions only for the latter)
1950-1972 two semiannual, + annual
2020-2022 monthly               (single source)
1657-1949 semiannual, + two annual

probably just polynomials:
2023-2033 quarterly
1610-1656 annual, + decennial
-2000-1600 annual, + centurial


=end comment


=begin comment
 1. figure out how to merge the segments into five tables, two
    real ones and two fake ones:
    1. semiannual   1657-1972
    2. monthly      1973-2026
    3. annual      -2000-1656 (historical polynomials)
    4. quarterly    2026-2033 (predicted values)
    5. annual       2033-3000 (Jirkaj only)

        table 1 semiannual
         1657-1800   semiannual   h0;    decennial s2;
         1801-1949   semiannual   h1
         1950-1972   semiannual h2 Z s4

        first step only merges the decennials:
        @s2 Z @j2.grep({ .[0] %% 10 })
        still need to merge this back into the rest of @j2

        table 2 monthly
         1973-1983    monthly m1; semiannual h3 Z s5
         1984-2019    monthly m2; semiannual   s6
         2020-2026    monthly m3

        table 3 annual (with supplement from sauter)
        -2000-1609   centurial s0
         1610-1656   decennial s1

        table 4 quarterly
         2026-2033   quarterly q, with annual supplement j8

        table 5 annual
         2034-3000    just j8



my @h0 = @h[  0..287];  # 1657 to 1800
my @h1 = @h[288..585];  # 1801 to 1949
my @h2 = @h[586..631];  # 1950 to 1972
my @h3 = @h[632..*];    # 1973 to 1984
my @m1 = @m[0..130];    # 1973 to 1983
my @m2 = @m[131..562];  # 1984 to 2019
my @m3 = @m[563..*];    # 2020 to 2026
my @s0 = @s[  0.. 37];  # one per century, -2000 to 1600
my @s1 = @s[ 38.. 42];  # one per decade,   1610 to 1650
my @s2 = @s[ 43.. 57];  # one per decade,   1660 to 1800
my @s3 = @s[ 58..206];  # one per year,     1801 to 1949
my @s4 = @s[207..252];  # twice per year,   1950 to 1972
my @s5 = @s[253..274];  # twice per year,   1973 to 1983
my @s6 = @s[275..*];    # twice per year,   1984 to 2019
my @j0 = @j[0..2608];           # -2000 to 1609 annual
my @j1 = @j[2609..2655];        # 1610 to 1656  annual
my @j2 = @j[2656..2799];        # 1657 to 1800  annual
my @j3 = @j[2800..2948];        # 1801 to 1949  annual
my @j4 = @j[2949..2971];        # 1950 to 1972  annual
my @j5 = @j[2972..2982];        # 1973 to 1983  annual
my @j6 = @j[2983..3018];        # 1984 to 2019  annual
my @j7 = @j[3019..3025];        # 2020 to 2026  annual
my @j8 = @j[3026..3032];        # 2027 to 2033  annual
my @j9 = @j[3033..*];           # 2034 to 3000  annual


=end comment

# And only now when I'm getting into this actual merge do I see
# that the entire @j array should just be turned into a hash
# keyed on year, and each time hit a whole-number year (or a gap
# between whole-numbered years) we just insert the value for
# that year looked up in the hash. We do this like so:
#
#       my %j = @j.map({.[0]=>.[1]});
# (when working with this hash, for sorted keys, use
#       %j.keys.sort({.Rat})
# because otherwise the keys are treated as alphabetically and
# not numerically)
#
# That puts @j off to the side,
# and leaves us with just the problem of how to merge the
# *other* lists.
# 1. turn @j into a hash keyed on year
# 2. merge @s3 into this hash (double valued 1801 to 1949)
#
# Ultimately the values of this hash are going to be subhashes
# keyed by the fractional parts of the year, and the elements of
# these subhashes are going to be actual delta-tee values,
# tagged with their provenance. I'll almost certainly want to
# redesign this data structure, but what I describe here will
# suffice for initial hacking.
