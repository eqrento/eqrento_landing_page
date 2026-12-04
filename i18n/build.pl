#!/usr/bin/env perl
# EQrento – the Polish and Dutch versions of the site (pl/, nl/), generated from the English pages.
#
# The English pages in the repository root are the source. Every text a visitor sees is a "segment": the text of a
# heading, paragraph, button, menu item, table cell…, plus the alt / title / aria-label / placeholder texts, the page
# title and the descriptions for search engines and link previews. i18n/strings/*.txt hold each segment's English text
# with its translations, in the order of the page:
#
#   # h1.hero__title
#   en: Your rental business,<br>automated end to end.
#   pl: Twoja wypożyczalnia,<br>zautomatyzowana od oferty po fakturę.
#   nl: Jouw verhuurbedrijf,<br>van offerte tot factuur geautomatiseerd.
#
# Segments used on two or more pages (header, menu, footer, cookie banner, demo form…) are in _shared.txt, the rest in
# the page's own file (index.txt for index.html …). Translations that no page uses any more move to _unused.txt.
# Inline pictures inside a text are written {svg1}, {img1}…; keep them (and any <tags>) in the translation.
# "pl: =" means "the same as the English text" (names: EQrento, Teltonika…).
#
#   perl i18n/build.pl           update the tables from the English pages, then write pl/*.html, nl/*.html and the
#                                sitemap; the English pages get their hreflang links and language switcher links
#   perl i18n/build.pl check     write nothing; exit 1 if a generated page is out of date or a translation is missing
#   perl i18n/build.pl status    what is missing, per page and language
#
# Never edit pl/*.html or nl/*.html by hand: change the English page and/or the translation, then run the build.
# More in i18n/README.md.
use strict;
use warnings;
use utf8;
use Encode qw(decode encode);
use File::Basename qw(dirname);
use Cwd qw(abs_path);

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

my $ROOT = abs_path(dirname(abs_path($0)) . '/..');
chdir $ROOT or die "cannot enter $ROOT\n";

my $SITE   = 'https://eqrento.com/';
my @LANGS  = qw(pl nl);                       # generated languages; English is the source
my @ALL    = ('en', @LANGS);
my %NAME   = (en => 'English', pl => 'Polski', nl => 'Nederlands');
my %LOCALE = (en => 'en_US', pl => 'pl_PL', nl => 'nl_NL');
# the pages with a Polish and Dutch version (a page missing from the root – case-study.html on the live branch – is skipped)
my @PAGES = qw(index.html pricing.html offers-contracts.html equipment.html transport.html gps-telematics.html
               service.html warehouse.html equipment-sales.html invoicing.html ai-assistant.html case-study.html
               privacy-policy.html cookie-policy.html);
my $DIR = 'i18n/strings';

my $cmd = shift(@ARGV) // 'build';
die "usage: perl i18n/build.pl [build|extract|check|status]\n" unless $cmd =~ /^(build|extract|check|status)$/;

my @pages = grep { -f $_ } @PAGES;
my %is_page = map { (my $n = $_) =~ s/\.html$//; ($n => 1, $_ => 1) } @pages;

# ---------------------------------------------------------------- files
sub slurp {
  my ($f) = @_;
  open my $fh, '<:raw', $f or die "$f: $!\n";
  local $/; my $b = <$fh>; close $fh;
  return decode('UTF-8', $b, Encode::FB_CROAK);
}
sub spew {   # writes only when the content changed; returns 1 if it did
  my ($f, $s) = @_;
  return 0 if -f $f && slurp($f) eq $s;
  my $d = dirname($f); mkdir $d unless -d $d;
  open my $fh, '>:raw', $f or die "$f: $!\n";
  print $fh encode('UTF-8', $s); close $fh;
  return 1;
}

# ---------------------------------------------------------------- HTML: tokens and a tree with source positions
my %VOID   = map { $_ => 1 } qw(area base br col embed hr img input link meta param source track wbr);
my %INLINE = map { $_ => 1 } qw(a abbr b bdi bdo br cite code data dfn em i img input kbd mark q s samp small
                                span strong sub sup svg time u var wbr);
my %RAW    = map { $_ => 1 } qw(script style);

sub parse {
  my ($s) = @_;
  my @tok; my $len = length $s;
  pos($s) = 0;
  while (pos($s) < $len) {
    my $p = pos($s);
    if ($s =~ /\G<!--.*?-->/gcs) { push @tok, { t => 'comment', s => $p, e => pos($s) }; next }
    if ($s =~ /\G<![^>]*>/gc) { push @tok, { t => 'decl', s => $p, e => pos($s) }; next }
    if ($s =~ /\G<\/([A-Za-z][\w:.-]*)\s*>/gc) { push @tok, { t => 'end', n => lc $1, s => $p, e => pos($s) }; next }
    if ($s =~ /\G<([A-Za-z][\w:.-]*)((?:\s+[^\s"'>\/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'=<>`]+))?)*)\s*(\/?)>/gc) {
      my ($n, $a, $sc, $nl) = (lc $1, $2, $3, length $1);
      push @tok, { t => 'start', n => $n, a => $a, as => $p + 1 + $nl, s => $p, e => pos($s), sc => $sc ? 1 : 0 };
      if ($RAW{$n} || $n eq 'title' || $n eq 'textarea') {
        my $q = pos($s);
        if ($s =~ /\G.*?(?=<\/\Q$n\E\s*>)/gcs) {
          push @tok, { t => $RAW{$n} ? 'raw' : 'text', s => $q, e => pos($s) } if pos($s) > $q;
        }
      }
      next;
    }
    if ($s =~ /\G[^<]+/gc) { push @tok, { t => 'text', s => $p, e => pos($s) }; next }
    $s =~ /\G</gc; push @tok, { t => 'text', s => $p, e => pos($s) };
  }
  my $root = { t => 'el', n => '#root', a => '', kids => [], s => 0, e => $len };
  my @st = ($root);
  for my $k (@tok) {
    if ($k->{t} eq 'start') {
      my $el = { t => 'el', n => $k->{n}, a => $k->{a}, as => $k->{as}, s => $k->{s}, te => $k->{e}, kids => [] };
      push @{ $st[-1]{kids} }, $el;
      if ($VOID{$k->{n}} || $k->{sc}) { $el->{e} = $k->{e} } else { push @st, $el }
    } elsif ($k->{t} eq 'end') {
      my $i = $#st; $i-- while $i > 0 && $st[$i]{n} ne $k->{n};
      next if $i == 0;                                            # a stray end tag
      while ($#st > $i) { my $x = pop @st; $x->{e} = $k->{s} }    # closed implicitly
      my $x = pop @st; $x->{e} = $k->{e};
    } elsif ($k->{t} ne 'decl') {
      push @{ $st[-1]{kids} }, $k;
    }
  }
  $_->{e} //= $len for @st;
  return $root;
}

sub attr {   # the value of an attribute in a start tag's attribute string
  my ($a, $name) = @_;
  return undef unless defined $a;
  while ($a =~ /([^\s"'>\/=]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?/g) {
    next unless lc($1) eq $name;
    return $2 // $3 // $4 // '';
  }
  return undef;
}
sub no_translate { my ($el) = @_; return $el->{t} eq 'el' && (attr($el->{a}, 'translate') // '') eq 'no' }

my $SRC;   # the page being read
sub has_text {   # visible text in a node (a lone &nbsp; is not text)
  my ($n) = @_;
  if ($n->{t} eq 'text') {
    my $x = substr($SRC, $n->{s}, $n->{e} - $n->{s});
    $x =~ s/&nbsp;|&#160;|\x{A0}//g;
    return $x =~ /\S/ ? 1 : 0;
  }
  return 0 unless $n->{t} eq 'el';
  return 0 if no_translate($n) || $RAW{$n->{n}};
  for (@{ $n->{kids} }) { return 1 if has_text($_) }
  return 0;
}
sub is_inline {
  my ($n) = @_;
  return 1 if $n->{t} eq 'text' || $n->{t} eq 'comment';
  return 0 unless $n->{t} eq 'el' && $INLINE{$n->{n}};
  return has_text($n) ? 0 : 1 if $n->{n} eq 'svg';             # an icon is a picture; a diagram with labels is a block
  for (@{ $n->{kids} }) { return 0 unless is_inline($_) }
  return 1;
}
sub ctx_of {
  my ($el) = @_;
  my $c = attr($el->{a}, 'class') // '';
  ($c) = split ' ', $c;
  return $el->{n} . ($c ? ".$c" : '');
}

# ---------------------------------------------------------------- segments of a page
my %TATTR = map { $_ => 1 } qw(alt title aria-label placeholder data-label data-yearly data-monthly);
my %META  = map { $_ => 1 } qw(description og:title og:description og:image:alt twitter:title twitter:description twitter:image:alt);

sub segments {
  my ($src) = @_;
  $SRC = $src;
  my $root = parse($src);
  my @seg;
  my $flush; $flush = sub {
    my ($run, $ctx) = @_;
    my @r = @$run;
    while (1) {
      shift @r while @r && !has_text($r[0]);
      pop @r while @r && !has_text($r[-1]);
      return unless @r;
      if (@r == 1 && $r[0]{t} eq 'el') { $ctx = $r[0]; @r = @{ $r[0]{kids} }; next }   # one element: its content
      last;
    }
    # elements with no text of their own between them (a row of links, a name with its description): one segment each
    if (!grep { $_->{t} eq 'text' && has_text($_) } @r) {
      $flush->([$_], $ctx) for grep { $_->{t} eq 'el' && has_text($_) } @r;
      return;
    }
    my ($a, $b) = ($r[0]{s}, $r[-1]{e});
    my $txt = substr($src, $a, $b - $a);
    $a += length $1 if $txt =~ /^(\s+)/;
    $b -= length $1 if $txt =~ /(\s+)$/;
    my $t = substr($src, $a, $b - $a);
    (my $plain = $t) =~ s/<[^>]*>//g;
    return unless $plain =~ /\p{L}/;                                # "01", "€199", "–": nothing to translate
    push @seg, { s => $a, e => $b, kind => 'text', ctx => ctx_of($ctx) };
  };
  my $walk; $walk = sub {
    my ($el) = @_;
    return if $RAW{$el->{n}} || no_translate($el);
    my @run;
    for my $k (@{ $el->{kids} }) {
      if (is_inline($k)) { push @run, $k; next }
      $flush->(\@run, $el); @run = ();
      $walk->($k) if $k->{t} eq 'el';
    }
    $flush->(\@run, $el);
  };
  $walk->($root);
  # attributes (not inside a text segment: those are translated with their text)
  my @attr;
  my $aw; $aw = sub {
    my ($el, $no) = @_;
    return if $RAW{$el->{n}};
    $no ||= no_translate($el);
    if (!$no && $el->{a} ne '') {
      my $a = $el->{a};
      while ($a =~ /([^\s"'>\/=]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?/g) {
        my $name = lc $1;
        my ($v, $vs);
        if    (defined $2) { ($v, $vs) = ($2, $-[2]) }
        elsif (defined $3) { ($v, $vs) = ($3, $-[3]) }
        elsif (defined $4) { ($v, $vs) = ($4, $-[4]) }
        else { next }
        my $ok = $TATTR{$name};
        if ($name eq 'content' && $el->{n} eq 'meta') {
          my $k = attr($a, 'name') // attr($a, 'property') // '';
          $ok = $META{$k};
          $name = "content=$k" if $ok;
        }
        next unless $ok && $v =~ /\p{L}\p{L}/;
        push @attr, { s => $el->{as} + $vs, e => $el->{as} + $vs + length($v), kind => 'attr', ctx => "$el->{n}\[$name]" };
      }
    }
    $aw->($_, $no) for grep { $_->{t} eq 'el' } @{ $el->{kids} };
  };
  $aw->($root, 0);
  for my $x (@attr) {
    push @seg, $x unless grep { $x->{s} >= $_->{s} && $x->{e} <= $_->{e} } grep { $_->{kind} eq 'text' } @seg;
  }
  @seg = sort { $a->{s} <=> $b->{s} } @seg;
  for my $g (@seg) {
    my $t = substr($src, $g->{s}, $g->{e} - $g->{s});
    my (@ph, %n);
    if ($g->{kind} eq 'text') {   # pictures inside a text become {svg1}, {img1}…
      $t =~ s{(<svg\b.*?</svg>|<img\b[^>]*>)}{
        my $m = $1; my ($k) = $m =~ /^<(\w+)/; $k = lc $k; push @ph, [$k . ++$n{$k}, $m]; '{' . $ph[-1][0] . '}'
      }gse;
    }
    $t =~ s/<!--.*?-->//gs;
    $t =~ s/\s+/ /g; $t =~ s/^ | $//g;
    $g->{key} = $t;
    $g->{ph} = { map { $_->[0] => $_->[1] } @ph };
  }
  return @seg;
}

# ---------------------------------------------------------------- translation tables
my (%TR, %NOTE, %SEEN_IN);   # $TR{$key}{$lang}
sub read_tables {   # the tables, then (for merging work done elsewhere) the files in $I18N_INCOMING, which win
  my @inc = $ENV{I18N_INCOMING} ? sort glob("$ENV{I18N_INCOMING}/*.txt") : ();
  for my $f ((sort glob("$DIR/*.txt")), @inc) {
    my $s = slurp($f); $s =~ s/\r\n/\n/g;
    my $key;
    for my $line (split /\n/, $s) {
      if ($line =~ /^en: (.*)$/) { $key = $1; next }
      next unless defined $key;
      if ($line =~ /^(\w\w): (.*)$/ && $1 ne 'en') { $TR{$key}{$1} = $2 if $2 ne '' || !defined $TR{$key}{$1}; next }
      if ($line =~ /^(\w\w):\s*$/) { next }
      if ($line =~ /^note: (.*)$/) { $NOTE{$key} = $1; next }
      undef $key if $line =~ /^\s*$/;
    }
  }
}
sub entry {
  my ($key, $ctx) = @_;
  my $e = "# $ctx\n" . "en: $key\n";
  $e .= "note: $NOTE{$key}\n" if defined $NOTE{$key};
  $e .= "$_: " . ($TR{$key}{$_} // '') . "\n" for @LANGS;
  return "$e\n";
}

# ---------------------------------------------------------------- typography of a translated text
sub typo {
  my ($t, $lang) = @_;
  my @p = split /(<[^>]*>|\{\w+\})/, $t;
  for my $x (@p) {
    next if $x =~ /^[<{]/;
    $x =~ s/ (–|—) /&nbsp;$1 /g;                                       # a dash never starts a line
    $x =~ s/(\d) (?=[\p{L}€%])/$1&nbsp;/g;                               # 30 dni, 199 €
    if ($lang eq 'pl') {                                                 # no one-letter word at the end of a line
      $x =~ s/(^|[\s(„"]|&nbsp;)([aiouwzAIOUWZ]) /$1$2&nbsp;/g for 1 .. 2;
    }
  }
  return join '', @p;
}
# numbers the local way. Polish: 1234,50 € and 12 345 € (4-digit numbers stay whole, as the browser's pl-PL format writes
# them, so the GPS calculator's figures look the same); Dutch: €1.234,50.
sub group {   # 1,234,567 → 1&nbsp;234&nbsp;567 (pl) / 1.234.567 (nl)
  my ($int, $lang) = @_;
  $int =~ s/\D//g;
  return $int if $lang eq 'pl' && length $int < 5;
  my $sep = $lang eq 'pl' ? '&nbsp;' : '.';
  1 while $int =~ s/^(\d+)(\d{3})(?=$|&|\.)/$1$sep$2/;
  return $int;
}
sub money {   # (1,234, 50) → 1234,50&nbsp;€ (pl) / €1.234,50 (nl)
  my ($int, $dec, $lang) = @_;
  my $n = group($int, $lang) . (defined $dec ? ",$dec" : '');
  return $lang eq 'pl' ? "$n&nbsp;€" : "€$n";
}
sub num_local {   # English number formats in a piece of Polish or Dutch page text
  my ($x, $lang, $translated) = @_;
  $x =~ s{(?<![\d,.#\w])(?:€\s?(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d{2}))?|(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?)(?!\d|[,.]\d)}{
    my ($eur, $cents, $int, $dec, $all) = ($1, $2, $3, $4, $&);
    defined $eur ? money($eur, $cents, $lang)                   # €1,234.50 → 1234,50 € / €1.234,50 – also in a translation
    : $translated || (index($int, ',') < 0 && !defined $dec) ? $all   # the rest of a translation is the translator's (“1.000” = a thousand in Dutch)
    : group($int, $lang) . (defined $dec ? ",$dec" : '')        # text that stays as in English: 1,000 → 1000 / 1.000; 6.5 → 6,5
  }ge;
  return $x;
}

# ---------------------------------------------------------------- page names and links
sub canon_of {
  my ($src) = @_;
  my ($u) = $src =~ /<link rel="canonical" href="([^"]+)"/ or return undef;
  return $u;
}
sub path_of { my ($u) = @_; $u =~ s/^\Q$SITE\E//; return $u }   # "" for the home page, "pricing", "privacy-policy.html"
sub url_for { my ($lang, $path) = @_; return $SITE . ($lang eq 'en' ? '' : "$lang/") . $path }

sub rel_link {   # a link from a page in language $from to the same page ($path) in language $to
  my ($from, $to, $path) = @_;
  my $p = $path eq '' ? './' : $path;
  return $p if $from eq $to;
  return ($from eq 'en' ? '' : '../') . ($to eq 'en' ? ($path eq '' ? '' : $path) : "$to/$path") || './';
}

sub fix_url {   # a relative URL in a page one folder down: pages of the site stay, the rest gets "../"
  my ($u) = @_;
  return $u if $u eq '' || $u =~ m{^(?:[a-z][a-z0-9+.-]*:|/|#|\?)}i;
  my ($path) = $u =~ /^([^?#]*)/;
  (my $bare = $path) =~ s{^\./}{};
  return $u if $bare eq '' || $bare eq 'index.html' || $bare eq 'index' || $is_page{$bare};
  return "../$u";
}
sub fix_srcset { my ($v) = @_; return join ', ', map { my ($u, @r) = split ' ', $_; join ' ', fix_url($u), @r } split /\s*,\s*/, $v }

# ---------------------------------------------------------------- the switcher and the head of a page
sub switcher_links {   # sets the href/aria-current of the links in <nav class="lang …"> for a page in $lang, and the
                       # button that opens the list (since 4 Dec 2026 a drop-down): the flag and code of the current
                       # language in .lang__now, „Language: English” / „Język: Polski” / „Taal: Nederlands” in aria-label
  my ($s, $lang, $path) = @_;
  $s =~ s{(<nav class="lang\b.*?</nav>)}{
    my $nav = $1;
    $nav =~ s{<a\b([^>]*)>}{
      my $a = $1; my $to = attr($a, 'hreflang') // '';
      if ($to ne '') {
        my $href = rel_link($lang, $to, $path);
        $a =~ s/\shref="[^"]*"/ href="$href"/;
        $a =~ s/\saria-current="[^"]*"//;
        $a .= ' aria-current="true"' if $to eq $lang;
      }
      "<a$a>"
    }ge;
    if ($nav =~ /<button class="lang__toggle"/) {
      my ($now, $name);
      while ($nav =~ m{<a\b([^>]*)>(.*?)</a>}gs) { ($now, $name) = ($2, attr($1, 'aria-label')) if (attr($1, 'hreflang') // '') eq $lang }
      die "the language list has no link for $lang\n" unless defined $now;
      my $label = attr(($nav =~ /^<nav\b([^>]*)>/)[0], 'aria-label') // '';
      $nav =~ s{(<span class="lang__now">).*?(</span>)}{$1$now$2}s;
      $nav =~ s{(<button class="lang__toggle"[^>]*?\saria-label=")[^"]*"}{$1 . ($label ne '' ? "$label: " : '') . ($name // uc $lang) . '"'}e;
    }
    $nav
  }gse;
  return $s;
}
sub sync_en {   # the English page: hreflang links after the canonical link, the switcher's links
  my ($s, $path) = @_;
  my $nl = $s =~ /\r\n/ ? "\r\n" : "\n";
  $s =~ s{[ \t]*<link rel="alternate" hreflang="[^"]*" href="[^"]*">\r?\n}{}g;
  my $block = '';
  for my $l (@ALL, 'x-default') {
    my $u = url_for($l eq 'x-default' ? 'en' : $l, $path);
    $block .= qq{  <link rel="alternate" hreflang="$l" href="$u">$nl};
  }
  $s =~ s{(<link rel="canonical" href="[^"]*">\r?\n)}{$1$block};
  return switcher_links($s, 'en', $path);
}

# ---------------------------------------------------------------- one page in one language
my (%MISSING, @WARN);
sub numbers { my ($t) = @_; $t =~ s/\{\w+\}|<[^>]*>|&#?\w+;//g; my @n = map { s/[.,\x{A0} ]//gr } $t =~ /\d+(?:[.,\x{A0} ]\d{3})*(?:[.,]\d+)?/g; return join ',', sort @n }
sub tags { my ($t) = @_; my @t = grep { !/^<\/?(?:br|wbr)\b|^<\/?span class="nowrap"|^<\/span>/ } $t =~ /(<\/?(?:a|b|strong|em|i|span|small|sup|sub|abbr|code|time|mark|q)\b[^>]*>)/g; return join '', sort @t }

sub render {
  my ($page, $lang, $src, $segs) = @_;
  my $canon = canon_of($src) // die "$page: no canonical link\n";
  my $path = path_of($canon);
  my $out = $src;
  for my $g (reverse @$segs) {
    my $tr = $TR{ $g->{key} }{$lang};
    my $missing = !defined $tr || $tr eq '';
    if ($missing) { $MISSING{$page}{$lang}++; next }
    my $same = $tr eq '=';
    $tr = $g->{key} if $same;
    if (!$missing && $TR{ $g->{key} }{$lang} ne '=') {
      # (a checked difference – “5 pm” = „17:00” – is marked in the table with a line “note: numbers checked”)
      push @WARN, "$page [$lang] numbers differ: «$g->{key}» → «$tr»"
        if numbers($g->{key}) ne numbers($tr) && ($NOTE{ $g->{key} } // '') !~ /numbers checked/i;
      push @WARN, "$page [$lang] tags differ: «$g->{key}» → «$tr»" if $g->{kind} eq 'text' && tags($g->{key}) ne tags($tr);
    }
    if ($g->{kind} eq 'text') {
      $tr = typo($tr, $lang) unless $g->{ctx} =~ /^title\b/;
      $tr =~ s/\{(\w+)\}/exists $g->{ph}{$1} ? $g->{ph}{$1} : "{$1}"/ge;
      $tr = "\x{E000}$tr\x{E001}" unless $same;   # a translator's text: marked for the number pass below
    } else {
      push @WARN, "$page [$lang] an attribute translation has \" or <: «$tr»" if $tr =~ /["<]/;
    }
    substr($out, $g->{s}, $g->{e} - $g->{s}) = $tr;
  }
  # the head
  $out =~ s/<html lang="en"/<html lang="$lang"/;
  $out =~ s{(<link rel="canonical" href=")\Q$SITE\E}{$1$SITE$lang/};
  $out =~ s{(<meta property="og:url" content=")\Q$SITE\E}{$1$SITE$lang/};
  $out =~ s{(<meta property="og:locale" content=")en_US"}{$1$LOCALE{$lang}"};
  # Polish letters (ą, ę, ł …) are in the second Sora file: preloaded with the first, so the text does not change font
  $out =~ s{([ \t]*)(<link rel="preload" href="assets/fonts/sora-latin-wght-normal\.woff2"[^>]*>)(\r?\n)}
           {$1$2$3$1<link rel="preload" href="assets/fonts/sora-latin-ext-wght-normal.woff2" as="font" type="font/woff2" crossorigin>$3} if $lang eq 'pl';
  # the browser-language redirect (and its comment line): English pages only
  $out =~ s{(?:[ \t]*<!-- a Polish or Dutch browser [^\n]*-->\r?\n)?[ \t]*<script src="assets/js/lang\.js[^"]*"></script>\r?\n}{};
  # links and pictures: one folder down
  $out =~ s{(<(?!/)[A-Za-z][\w:.-]*)((?:\s+[^\s"'>\/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'=<>`]+))?)*)(\s*/?>)}{
    my ($open, $a, $close) = ($1, $2, $3);
    $a =~ s{(\s(?:href|src|poster|action|data-src)=")([^"]*)"}{$1 . fix_url($2) . '"'}ge;
    $a =~ s{(\s(?:srcset|data-srcset)=")([^"]*)"}{$1 . fix_srcset($2) . '"'}ge;
    # pictures a script puts in later (data-photo, data-screen of the home page's feature tabs): only values that are
    # asset paths – other data-* values (data-d, data-yearly …) are not addresses
    $a =~ s{(\sdata-(?!srcset=)[\w-]+=")(assets/[^"]*)"}{$1 . fix_url($2) . '"'}ge;
    $a =~ s{(\sdata-(?:yearly|monthly)=")€(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d{2}))?(?=")}{my ($at, $i, $c) = ($1, $2, $3); $at . money($i, $c, $lang)}ge;   # pricing.js shows these
    "$open$a$close"
  }ge;
  $out = switcher_links($out, $lang, $path);
  {   # numbers and euro amounts in the text (num_local); the marks around translated texts go
    my @p = split /(<!--.*?-->|<script\b.*?<\/script>|<style\b.*?<\/style>|<[^>]*>)/s, $out;
    my $in = 0;
    for my $x (@p) {
      next if $x =~ /^</;
      $x = join '', map {
        $_ eq "\x{E000}" ? do { $in = 1; '' } : $_ eq "\x{E001}" ? do { $in = 0; '' } : num_local($_, $lang, $in)
      } split /([\x{E000}\x{E001}])/, $x;
    }
    $out = join '', @p;
    push @WARN, "$page [$lang] a translation mark was left in a tag or script" if $out =~ /[\x{E000}\x{E001}]/;
    $out =~ s/[\x{E000}\x{E001}]//g;
  }
  my $nl = $src =~ /\r\n/ ? "\r\n" : "\n";
  my $note = "<!-- Generated by i18n/build.pl from ../$page and i18n/strings/ – do not edit this file: change the English"
           . " page or the translation, then run: perl i18n/build.pl -->$nl";
  $out =~ s/^(<!doctype html>\r?\n)/$1$note/i;
  return $out;
}

# ---------------------------------------------------------------- the sitemap: each English page with its pl/ and nl/ twins
sub sitemap {
  my ($s) = @_;
  my $nl = $s =~ /\r\n/ ? "\r\n" : "\n";
  $s =~ s{[ \t]*<url>\s*<loc>\Q$SITE\E(?:pl|nl)/.*?</url>\r?\n}{}gs;   # the old translated entries
  my %paths = map { (path_of(canon_of(slurp($_)) // '') => 1) } @pages;
  $s =~ s{([ \t]*)<url>\s*<loc>\Q$SITE\E([^<]*)</loc>(.*?)</url>\r?\n}{
    my ($ind, $path, $rest) = ($1, $2, $3);
    my $u = "$ind<url>$nl$ind  <loc>$SITE$path</loc>$rest</url>$nl";
    $u .= join '', map { "$ind<url>$nl$ind  <loc>$SITE$_/$path</loc>$rest</url>$nl" } @LANGS if $paths{$path};
    $u
  }gse;
  return $s;
}

# ---------------------------------------------------------------- main
read_tables();
my (%order, @shared_order, %page_keys, %key_pages, %ctx);
my %SEGS;
for my $page (@pages) {
  my $src = slurp($page);
  my @segs = segments($src);
  $SEGS{$page} = [\@segs, $src];
  for my $g (@segs) {
    my $k = $g->{key};
    $ctx{$k} //= $g->{ctx};
    push @{ $page_keys{$page} }, $k unless $SEEN_IN{$page}{$k}++;
    $key_pages{$k}{$page} = 1;
  }
}
# tables: shared keys (2+ pages) in _shared.txt, the rest per page, unused translations in _unused.txt
my %done; my %file;
my %used = map { $_ => 1 } keys %key_pages;
for my $page (@pages) {
  (my $base = $page) =~ s/\.html$//;
  for my $k (@{ $page_keys{$page} }) {
    my $n = keys %{ $key_pages{$k} };
    if ($n > 1) { next if $done{$k}++; $file{_shared} .= entry($k, "$ctx{$k} · $n pages") }
    else { $file{$base} .= entry($k, $ctx{$k}) }
  }
}
my @unused = grep { my $k = $_; !$used{$k} && grep { ($TR{$k}{$_} // '') ne '' } @LANGS } sort keys %TR;
$file{_unused} = join '', map { entry($_, 'no longer on any page') } @unused;

my $head = "# EQrento translations – %s. Written by perl i18n/build.pl from the English pages: edit only the pl:, nl: and\n"
         . "# note: lines (en: is the key; a changed English text becomes a new entry). See i18n/README.md.\n\n";
my %title = (_shared => 'texts used on two or more pages (header, menu, footer, cookie banner, demo form…)',
             _unused => 'translations of texts no page uses any more (kept for reference)');
my $changed = 0;
if ($cmd eq 'build' || $cmd eq 'extract') {
  for my $f (sort keys %file) {
    next if $f eq '_unused' && $file{$f} eq '';
    my $t = sprintf($head, $title{$f} // "$f.html") . $file{$f};
    $changed += spew("$DIR/$f.txt", $t);
  }
  for my $f (glob("$DIR/*.txt")) { (my $b = $f) =~ s{.*/|\.txt$}{}g; unlink $f unless exists $file{$b} }
}
if ($cmd eq 'extract') {
  my ($n, $w) = (0, 0);
  for my $k (keys %key_pages) { $n++; (my $p = $k) =~ s/<[^>]*>|\{\w+\}|&\w+;/ /g; $w += () = $p =~ /\S+/g }
  print "Tables updated: $n segments, about $w English words ($changed file(s) written).\n";
  exit 0;
}

my @stale;
for my $page (@pages) {
  my ($segs, $src) = @{ $SEGS{$page} };
  my $path = path_of(canon_of($src) // die "$page: no canonical link\n");
  my $en = sync_en($src, $path);
  if ($en ne $src) {
    if ($cmd eq 'build') { spew($page, $en); $changed++; ($segs) = [segments($en)]; $src = $en; @{ $SEGS{$page} } = ($segs, $src) }
    else { push @stale, "$page (hreflang links or language switcher)" }
  }
  for my $lang (@LANGS) {
    my $out = render($page, $lang, $src, $segs);
    my $f = "$lang/$page";
    if ($cmd eq 'build') { $changed += spew($f, $out) }
    elsif (!-f $f || slurp($f) ne $out) { push @stale, $f }
  }
}
# a generated page whose English page is gone (case-study.html on a publish branch made from the live commit) is removed,
# so it never goes out with the publish
for my $lang (@LANGS) {
  for my $f (glob("$lang/*.html")) {
    (my $page = $f) =~ s{^[a-z]+/}{};
    next if $is_page{$page} || slurp($f) !~ /<!-- Generated by i18n\/build\.pl/;
    if ($cmd eq 'build') { unlink $f or die "$f: $!\n"; $changed++; print "  removed $f ($page is not in the root)\n" }
    else { push @stale, "$f (generated, but $page is not in the root)" }
  }
}
if (-f 'sitemap.xml') {
  my $s = slurp('sitemap.xml'); my $t = sitemap($s);
  if ($t ne $s) { if ($cmd eq 'build') { spew('sitemap.xml', $t); $changed++ } else { push @stale, 'sitemap.xml' } }
}

# ---------------------------------------------------------------- report
my $total_missing = 0;
for my $page (@pages) {
  my @m = map { $MISSING{$page}{$_} ? "$_ $MISSING{$page}{$_}" : () } @LANGS;
  next unless @m;
  $total_missing += $MISSING{$page}{$_} // 0 for @LANGS;
  print "  missing translations in $page: ", join(', ', @m), "\n";
}
my %w; print "  warning: $_\n" for grep { !$w{$_}++ } @WARN;
if ($cmd eq 'build') {
  print $changed ? "Done: $changed file(s) written.\n" : "Done: nothing to change.\n";
  print $total_missing ? "Not translated yet: $total_missing segment(s) – they stay in English (see above).\n" : "Every segment is translated.\n";
} elsif ($cmd eq 'check') {
  print "  out of date: $_\n" for @stale;
  if (@stale || $total_missing) {
    print "Language versions: ", (@stale ? scalar(@stale) . " file(s) out of date – run: perl i18n/build.pl. " : ''),
          ($total_missing ? "$total_missing translation(s) missing." : ''), "\n";
    exit 1;
  }
  print "Language versions are up to date and complete.\n";
} else {
  print $total_missing ? "Missing: $total_missing\n" : "Every segment is translated.\n";
}
