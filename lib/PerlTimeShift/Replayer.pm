package PerlTimeShift::Replayer;

use strict;
use warnings;
use PerlTimeShift::Snapshot;
use PerlTimeShift::Filesystem;
use PerlTimeShift::Sandbox;
use File::Spec;

sub new {
    my ($class, %args) = @_;
    my $self = {
        storage_dir => $args{storage_dir} || File::Spec->rel2abs('.ptimeshift/snapshots'),
        blob_dir    => $args{blob_dir}    || File::Spec->rel2abs('.ptimeshift/blobs'),
    };
    return bless $self, $class;
}

sub storage_dir { shift->{storage_dir} }
sub blob_dir    { shift->{blob_dir} }

sub rewind {
    my ($self, $snapshot) = @_;
    my $fs = PerlTimeShift::Filesystem->new(root => File::Spec->rel2abs('.'));
    
    my $target_state = $snapshot->state_before;
    my $current_state = $fs->snapshot();
    
    # 1. Restore/Overwrite files from target state
    for my $rel_path (keys %$target_state) {
        my $target_hash = $target_state->{$rel_path};
        
        if (!exists $current_state->{$rel_path} || $current_state->{$rel_path} ne $target_hash) {
            print "Restoring: $rel_path\n";
            $fs->restore_file($rel_path, $target_hash, $self->blob_dir);
        }
    }
    
    # 2. Remove files not in target state
    for my $rel_path (keys %$current_state) {
        if (!exists $target_state->{$rel_path}) {
            print "Removing: $rel_path\n";
            unlink File::Spec->catfile($fs->root, $rel_path);
        }
    }
    
    print "Rewind to " . $snapshot->id . " complete.\n";
}

sub replay {
    my ($self, $snapshot) = @_;
    
    my $sandbox = PerlTimeShift::Sandbox->new();
    my $sb_ctx = $sandbox->create_env($snapshot->id . "_replay");
    
    # Set environment from original snapshot + sandbox virtualization
    my %env = %{$snapshot->env_before};
    $env{HOME} = $sb_ctx->{home};
    $env{TMPDIR} = $sb_ctx->{tmp};
    
    print "Replaying in Sandbox: " . $sb_ctx->{path} . "\n";
    print "Replaying: " . $snapshot->command . " " . join(" ", @{$snapshot->args}) . "\n";
    
    my $cmd_str = join(' ', map { /\s/ ? "\"$_\"" : $_ } ($snapshot->command, @{$snapshot->args}));
    
    {
        local %ENV = %env;
        system($cmd_str);
    }
    
    my $exit_code = $? >> 8;
    print "Replay finished with exit code: $exit_code (Original: " . $snapshot->exit_code . ")\n";
    
    return $exit_code;
}

1;
