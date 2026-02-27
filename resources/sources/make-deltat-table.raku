#!/usr/bin/env raku

my $jirkaj     = 'deltat-jirkaj.source';       # -2000 to +2019
# drop header, map BCE years to negative years,
#              change HH:MM to seconds only
# also need to get JDE from the roman half-year given here
my @j = $jirkaj.IO.lines[6..*].map({[ .words ]})
               .map({[ .[0] * (.[1] eq 'BC' ?? -1 !! 1), .[2] ]})
               .map({[ .[0], |.[1].split(':') ]})
               .map:{[ .[0], .[1].Int * 3600 + .[2].Int * 60 ]};
my @j1 = @j[0..2608];           # -2000 to 1609
my @j2 = @j[2609..2655];        # 1610 to 1656
my @j3 = @j[2656..2948];        # 1657 to 1949
my @j4 = @j[2949..2971];        # 1950 to 1972
my @j5 = @j[2972..2982];        # 1973 to 1983
my @j6 = @j[2983..3018];        # 1984 to 2019
my @j7 = @j[3019..3025];        # 2020 to 2026
my @j8 = @j[3026..3032];        # 2027 to 2033


my $sauter     = 'deltat-sauter.source';       # -0999 to +2999
# reorder to year, JD, deltaT
my @s = $sauter.IO.lines.map({[ .words ]})
               .map:{[ .[0], .[2], .[1] ]};
my @s1 = @s[  0.. 37];   # one per century, -2000 to 1600
my @s2 = @s[ 38.. 57];   # one per decade,   1610 to 1800
my @s3 = @s[ 58..206];   # one per year,     1801 to 1949
my @s4 = @s[207..252];   # twice per year,   1950 to 1972
my @s5 = @s[253..274];   # twice per year,   1973 to 1983
my @s6 = @s[275..*];     # twice per year,   1984 to 2019


my $quarterly  = 'deltat.preds';               # +2022 to +2033
# convert MJD to JD, reorder to [year, JD, deltaT], discard extra fields
# also need to get JDE from the roman quarter-year given here
my @q = $quarterly.IO.lines[1..*].map({ [ .words ] })
                  .map:{[ .[1].Rat, .[0]+2400000, .[2]  ]};



my $semiannual = 'historic_deltat.data';       # +1657 to +1984
# also need to get JDE from the roman half-year given here
my @h = $semiannual.IO.lines[2..*].map({[ .words ]})
                   .map:{[ .[0].Rat, .[1] ]};
my @h1 = @h[0..585];    # 1657 to 1949
my @h2 = @h[586..631];  # 1950 to 1972
my @h3 = @h[632..*];    # 1973 to 1984


my $monthly    = 'deltat.data';                # +1973 to +2026
# also need to get JDE from the roman-date given here
my @m = $monthly.IO.lines.map({[ .words ]});
my @m1 = @m[0..130];    # 1973 to 1983
my @m2 = @m[131..562];  # 1984 to 2019
my @m3 = @m[563..*];    # 2020 to 2026

repl;


=begin comment

-2000-1609                    s1   j1
 1610-1656                    s2   j2
 1657-1949              h1    s3   j3
 1950-1972              h2    s4   j4
 1973-1983    m1        h3    s5   j5
 1984-2019    m2              s6   j6
 2020-2026    m3                   j7
 2027-2033          q              j8

###### data-based: two tables
SEMIANNUAL TABLE 1657-1972
                        semiannual       annual
1950-1972                h2    s4             j4
1657-1949                h1              s3   j3

MONTHLY TABLE 1973-2026
             monthly    semiannual       annual
2020-2026    m3                               j7
1984-2019    m2                s4             j6
1973-1983    m1          h3    s4             j5

###### polynomial-based: three tables

QUARTERLY TABLE 2026-2033 predictions & polynomials only
           quarterly            annual
2027-2033   q                     j5

ANNUAL TABLE 1657-1972
           annual   decennial   centurial
 1610-1656   j2         s2
-2000-1609   j1                     s1

ANNUAL TABLE 2033-3000 Jirkaj only (j8)




Work shown below:

We have six different frequencies to compare.

These work out to four frequencies total, because the centurial
frequency of @s1 is overlapped by @j's annual frequency for its
entire range, and the quarterlies are predictions only and so
don't really count except that they're probably slightly better
than the available polynomial models.

annual:        -2000-1600 j,            + s1 centurial
annual:         1610-1656 j,            + s2 decennial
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

# vi: expandtab shiftwidth=8
