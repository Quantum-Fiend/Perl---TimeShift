use strict;
use warnings;
use Test::More tests => 3;
use FindBin;
use lib "$FindBin::Bin/../lib";
use PerlTimeShift::Filesystem;
use File::Temp qw(tempdir);
use File::Spec;

my $dir = tempdir(CLEANUP => 1);
my $file = File::Spec->catfile($dir, "test.txt");
open my $fh, ">", $file or die $!;
print $fh "hello world";
close $fh;

my $fs = PerlTimeShift::Filesystem->new(root => $dir);
my $state1 = $fs->snapshot();

ok(exists $state1->{'test.txt'}, "Found test.txt in snapshot");

open $fh, ">", $file or die $!;
print $fh "modified content";
close $fh;

my $state2 = $fs->snapshot();
my $deltas = $fs->diff($state1, $state2);

is(scalar(@$deltas), 1, "Found one delta");
is($deltas->[0]{type}, 'modified', "Delta type is modified");
