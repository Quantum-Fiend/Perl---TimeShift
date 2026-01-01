package PerlTimeShift::GC;

use strict;
use warnings;
use File::Spec;
use File::Path qw(remove_tree);

sub new {
    my ($class, %args) = @_;
    my $self = {
        storage_dir => $args{storage_dir},
        blob_dir    => $args{blob_dir},
        max_age     => $args{max_age} || 30, # days
    };
    return bless $self, $class;
}

sub collect {
    my ($self) = @_;
    my $storage = $self->{storage_dir};
    my $blobs   = $self->{blob_dir};
    
    return unless -d $storage && -d $blobs;
    
    # 1. Collect all referenced hashes
    my %referenced;
    opendir my $dh, $storage or die $!;
    while (my $f = readdir $dh) {
        next unless $f =~ /\.json(?:\.gz)?$/;
        my $path = File::Spec->catfile($storage, $f);
        my $snap = eval { PerlTimeShift::Snapshot->load($path) };
        next if $@;
        
        # Check state_before, state_after, and deltas
        for my $h (values %{$snap->{state_before} || {}}) { $referenced{$h} = 1; }
        for my $h (values %{$snap->{state_after} || {}})  { $referenced{$h} = 1; }
        for my $d (@{$snap->{deltas} || []}) {
            $referenced{$d->{hash}} = 1 if $d->{hash};
            $referenced{$d->{old_hash}} = 1 if $d->{old_hash};
            $referenced{$d->{new_hash}} = 1 if $d->{new_hash};
        }
    }
    closedir $dh;
    
    # 2. Sweep unreferenced blobs
    my $deleted = 0;
    my $saved_bytes = 0;
    opendir my $bh, $blobs or die $!;
    while (my $f = readdir $bh) {
        next if $f eq '.' || $f eq '..';
        my $hash = $f;
        $hash =~ s/\.gz$//;
        
        if (!$referenced{$hash}) {
            my $path = File::Spec->catfile($blobs, $f);
            my $size = -s $path;
            
            # Check age
            my $mtime = (stat($path))[9];
            my $age_days = (time() - $mtime) / (24 * 3600);
            
            if ($age_days >= 0) { # For now, delete all unreferenced
                unlink $path;
                $deleted++;
                $saved_bytes += $size;
            }
        }
    }
    closedir $bh;
    
    return ($deleted, $saved_bytes);
}

1;
