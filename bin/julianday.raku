#!/usr/bin/env raku
use lib $?FILE.IO.parent(2).absolute;   # NOT for distributed code
use Astro::JulianDay;

my %*SUB-MAIN-OPTS =
  :named-anywhere,             # allow named variables at any location
  :bundling,                   # allow bundling of named arguments
;

# multi MAIN( *@args, *%args ) { .say for @args; .say for %args.pairs; }

multi MAIN( IntStr $year,
            IntStr $month  = <1>,
            IntStr $day    = <1>,
            IntStr $hour   = <0>,
            IntStr $minute = <0>,
            IntStr $second = <0>,
            Bool  :$neg    = False,     #= negative year (BCE date)
) {
    my Long $long  .= new: $reflong;
    my Long $long0 .= new: 0;
    my Str @output = ($o // 'jgstap').comb;
    all(@output) eq any(<j g s t a p>) or die "unknown output calendar";
    unless @dates { @dates.push: DateTime.now.utc.julian-date }
    for @dates -> $nyct {
        my SHJD $shjd .= new: :$nyct, :long($long0);
        $shjd .= at-longitude: $long;
        if @output.any eq <a p>.any {
            with $shjd {
                $ldom =  .gregorian.day-of-month - .Acrimin.doq;
            }
        }
        put print-dates($shjd, @output, :$k).join(' ');
    }
}

sub print-dates( SHJD $j, @c, Bool :$l, Bool :$k ) {
    my @d;
    push @d, $j.gist(:$l) if @c.any eq 'j';
    push @d, $j.gregorian.Str if @c.any eq 'g';
    push @d, $j.Acrimin.gist(:$l :packed) if @c.any eq 'p';
    push @d, $j.Acrimin.gist(:$l :$k) if @c.any eq 'a';
    with $ldom { push @d, "(convaddend $ldom)" }
    push @d, $j.Tropical.gist(:$l) if @c.any eq 't';
    push @d, $j.Sidereal.gist(:$l) if @c.any eq 's';
    return @d;
}

=begin comment
#        with $long {
#            printf "%s\t(%s)\t%7.5f alt-prime radians\n",
#                $_.dms-gist,
#                $_.hms-gist,
#                ( $_.ref - (-169/360)%1 ) * 2 * pi
#        }

I removed the above code from the for@dates->$nyct loop, but
before I did I had written the following comment about it:

    As for "alt-prime" yes, we're using a different prime meridian
    with radians (namely 169 degrees W, which is also our IDL, if
    that can even work, otherwise I'll abandon this idea again).
    I had decided against doing anything with this until after the
    rest of the system was well-established, but it occurred that
    limiting its use to radians (unlikely to ever be used much with
    the standard prime-meridian/IDL system) was the way to go if I
    were to do it at all.

These are other old weird comments unrelated to the above.

    Notice the trick we use to get Local Mean Solar Time: we
    always take the current time in .utc and treat is as at
    longitude 0, and then use the .at-longitude method get
    correct LMST.  Not sure how we can (but probably should)
    build this into the module invisibly, but that'll come
    later.

    skeltrop was giving a date which is one higher than what
    I had thought the current skeltrop date to be.  This was
    noticeable because it was also happening to my birthday
    (13:32 instead of 13:33).  However, I think this was because
    I forgot to subtract 0.5 in SHJD.Tropical and add it back
    in in Tropical.SHJD, but that's fixed now, and my birthdatetime
    is coming up as 202:13:31.522 @7591

=end comment

# some other possibilities for longitude beside the default 74096
#
# 6597  : Sutro Baths / Great Hwy (in SF)
# 660344: Julia St (narrow north-south lot)
# 6613  : peak of Mt Diablo
# 76524 : dado's place on Jefferson
# 78260 : 8 Acornbrook Ln
# 78261 : mouth of Acornbrook Ln
# 78879 : D's place
#
# Or more generally:
#
# 569: westernmost islands of French Polynesia (just for comparison)
# 628: easternmost islands of French Polynesia (just for comparison)
# 660: Bay Area lat 15
# 741: Twin Cities lat 13
# 755: Elgin
# 756: O'Hare
# 757: the Loop and U of C
# 759: La Porte
# 764: IN/OH border
# 765: Cincinnati
# 766: Terrace Park
# 78 : Becca's neighborhood
# 79 : D's neighborhood
#
# and more locally
    # 74055 : Isilon
    # 74075 : 3737 Broadway
    # 74084 : Humboldt Av
    # 74086 : Bryant Av
    # 74093 : Park Av
    # 74104 : the cottage
    # 74108 : the river at Lake/Marshall


# 660: Bay Area (660 @15)
# 741: Twin Cities (741 @13)
# 755: Elgin  (755 @14)
# 765: Cincinnati (765 @14)

# vi: expandtab shiftwidth=4
