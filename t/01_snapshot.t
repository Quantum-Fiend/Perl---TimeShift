use strict;
use warnings;
use Test::More tests => 5;
use FindBin;
use lib "$FindBin::Bin/../lib";
use PerlTimeShift::Snapshot;
use File::Temp qw(tempdir);
use File::Spec;

my $snap = PerlTimeShift::Snapshot->new(
    command => 'echo',
    args    => ['hello'],
);

ok($snap->id, "Snapshot has an ID");
is($snap->command, 'echo', "Command matches");
is_deeply($snap->args, ['hello'], "Args match");

my $json = $snap->serialize();
my $snap2 = PerlTimeShift::Snapshot->deserialize($json);

is($snap2->id, $snap->id, "Serialization/Deserialization works for ID");
is($snap2->command, $snap->command, "Serialization/Deserialization works for Command");
