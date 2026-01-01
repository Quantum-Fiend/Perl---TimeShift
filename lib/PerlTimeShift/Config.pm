package PerlTimeShift::Config;

use strict;
use warnings;
use File::Spec;

sub new {
    my ($class, %args) = @_;
    my $self = {
        defaults => {
            storage_dir => '.ptimeshift/snapshots',
            blob_dir    => '.ptimeshift/blobs',
            temp_dir    => '.ptimeshift/tmp',
            secret      => 'ptimeshift-secret-123',
            compress    => 1,
            gc_max_age  => 30, # days
        },
        config => {},
    };
    bless $self, $class;
    $self->load();
    return $self;
}

sub load {
    my ($self) = @_;
    
    # 1. Start with defaults
    $self->{config} = { %{$self->{defaults}} };
    
    # 2. Look for .ptimeshiftrc in current dir or HOME
    my @paths = (
        File::Spec->catfile(File::Spec->curdir(), '.ptimeshiftrc'),
        File::Spec->catfile($ENV{HOME} || $ENV{USERPROFILE} || '.', '.ptimeshiftrc'),
    );
    
    for my $path (@paths) {
        if (-e $path && open my $fh, '<', $path) {
            while (my $line = <$fh>) {
                next if $line =~ /^\s*#/ || $line =~ /^\s*$/;
                if ($line =~ /^\s*(\w+)\s*=\s*(.*?)\s*$/) {
                    $self->{config}->{$1} = $2;
                }
            }
            close $fh;
            last; # Load only first found
        }
    }
    
    # 3. Environment variable overrides
    for my $key (keys %{$self->{defaults}}) {
        my $env_key = "PTIMESHIFT_" . uc($key);
        if (exists $ENV{$env_key}) {
            $self->{config}->{$key} = $ENV{$env_key};
        }
    }
}

sub get {
    my ($self, $key) = @_;
    return $self->{config}->{$key};
}

1;
