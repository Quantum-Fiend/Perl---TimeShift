package PerlTimeShift::Recorder;

use strict;
use warnings;
use PerlTimeShift::Snapshot;
use PerlTimeShift::Filesystem;
use File::Spec;
use File::Path qw(make_path);
use Time::HiRes qw(time);

use PerlTimeShift::Sandbox;
use Digest::SHA;

sub new {
    my ($class, %args) = @_;
    my $self = {
        storage_dir => $args{storage_dir} || File::Spec->rel2abs('.ptimeshift/snapshots'),
        blob_dir    => $args{blob_dir}    || File::Spec->rel2abs('.ptimeshift/blobs'),
        temp_dir    => $args{temp_dir}    || File::Spec->rel2abs('.ptimeshift/tmp'),
        secret      => $args{secret}      || 'ptimeshift-secret-123',
        compress    => $args{compress}    || 0,
    };
    make_path($self->{storage_dir}, $self->{blob_dir}, $self->{temp_dir});
    return bless $self, $class;
}

sub storage_dir { shift->{storage_dir} }
sub blob_dir    { shift->{blob_dir} }
sub temp_dir    { shift->{temp_dir} }
sub compress    { shift->{compress} }

sub run {
    my ($self, $command, @args) = @_;
    
    my $fs = PerlTimeShift::Filesystem->new(root => File::Spec->rel2abs('.'));
    my $sandbox = PerlTimeShift::Sandbox->new();
    my $snapshot = PerlTimeShift::Snapshot->new(
        command => $command,
        args    => \@args,
    );
    
    $snapshot->add_event('INFO', "Starting recording for '$command'");

    # 1. Sandbox & Determinism
    my $sb_ctx = $sandbox->create_env($snapshot->id);
    $snapshot->add_event('SBX', "Created sandbox at " . $sb_ctx->{path});
    
    # 2. Snapshot Before
    my %env_copy = %{$sb_ctx->{env}};
    my $state_before = $fs->snapshot($self->blob_dir, $self->compress);
    $snapshot->state_before($state_before);
    $snapshot->{env_before} = \%env_copy;
    
    $snapshot->add_event('FS', "Pre-execution filesystem snapshot completed");

    # 3. Execute and Capture with Signal Resistance
    my $out_file = File::Spec->catfile($self->temp_dir, "stdout.$$.tmp");
    my $err_file = File::Spec->catfile($self->temp_dir, "stderr.$$.tmp");
    
    my $cmd_str = join(' ', map { /\s/ ? "\"$_\"" : $_ } ($command, @args));
    my $full_cmd = $^O eq 'MSWin32' 
        ? "cmd /c \"$cmd_str > \"$out_file\" 2> \"$err_file\"\""
        : "$cmd_str > \"$out_file\" 2> \"$err_file\"";
    
    $snapshot->add_event('EXEC', "Running: $cmd_str");
    
    my $exit = 0;
    {
        local %ENV = %env_copy;
        local $SIG{INT} = local $SIG{TERM} = sub {
            $snapshot->add_event('WARN', "Interruption signal received!");
            # Attempt to finish the snapshot if possible
        };
        system($full_cmd);
        $exit = $?;
    }
    
    $snapshot->add_event('EXIT', "Finished with code: " . ($exit >> 8));

    # Read captures
    my $stdout = -e $out_file ? do { open my $fh, '<', $out_file; binmode $fh; local $/; <$fh> } : "";
    my $stderr = -e $err_file ? do { open my $fh, '<', $err_file; binmode $fh; local $/; <$fh> } : "";
    unlink $out_file, $err_file if -e $out_file;
    
    $snapshot->stdout($stdout);
    $snapshot->stderr($stderr);
    $snapshot->exit_code($exit >> 8);
    $snapshot->end_time(time());
    $snapshot->env_after({ %ENV });
    
    # 4. Snapshot After
    my $state_after = $fs->snapshot($self->blob_dir, $self->compress);
    $snapshot->state_after($state_after);
    $snapshot->add_event('FS', "Post-execution filesystem snapshot completed");

    # 5. Deltas
    my $deltas = $fs->diff($state_before, $state_after);
    $snapshot->deltas($deltas);
    
    # 6. Integrity
    $snapshot->add_event('SIGN', "Snapshot signed for integrity");
    $snapshot->sign($self->{secret});

    $snapshot->save($self->storage_dir, $self->compress);
    $snapshot->add_event('INFO', "Snapshot saved successfully");
    
    return $snapshot;
}

1;
