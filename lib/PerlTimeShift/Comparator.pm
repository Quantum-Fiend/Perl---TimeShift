package PerlTimeShift::Comparator;

use strict;
use warnings;
use PerlTimeShift::Filesystem;

sub new {
    my ($class, %args) = @_;
    return bless {}, $class;
}

sub compare {
    my ($self, $s1, $s2) = @_;
    my %results = (
        diverged => 0,
        diffs    => [],
    );

    # 1. Exit Code
    if ($s1->exit_code != $s2->exit_code) {
        $results{diverged} = 1;
        push @{$results{diffs}}, {
            type => 'EXIT_CODE',
            msg  => sprintf("Exit code drift: %d (S1) vs %d (S2)", $s1->exit_code, $s2->exit_code),
        };
    }

    # 2. Output
    if ($s1->stdout ne $s2->stdout) {
        $results{diverged} = 1;
        push @{$results{diffs}}, {
            type => 'STDOUT',
            msg  => "Stdout content has diverged.",
        };
    }
    if ($s1->stderr ne $s2->stderr) {
        $results{diverged} = 1;
        push @{$results{diffs}}, {
            type => 'STDERR',
            msg  => "Stderr content has diverged.",
        };
    }

    # 3. Filesystem State After
    my $fs = PerlTimeShift::Filesystem->new();
    my $fs_deltas = $fs->diff($s1->state_after, $s2->state_after);
    if (@$fs_deltas) {
        $results{diverged} = 1;
        for my $delta (@$fs_deltas) {
            push @{$results{diffs}}, {
                type => 'FILESYSTEM',
                msg  => sprintf("FS drift in %s: %s", $delta->{path}, $delta->{type}),
            };
        }
    }

    # 4. Environment After
    my $e1 = $s1->env_after;
    my $e2 = $s2->env_after;
    for my $key (keys %$e1) {
        if (!exists $e2->{$key} || $e1->{$key} ne $e2->{$key}) {
            $results{diverged} = 1;
            push @{$results{diffs}}, {
                type => 'ENV',
                msg  => "Environment key '$key' changed after execution.",
            };
        }
    }

    return \%results;
}

1;
