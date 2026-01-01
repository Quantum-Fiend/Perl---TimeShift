package PerlTimeShift::Sandbox;

use strict;
use warnings;
use File::Spec;
use File::Path qw(make_path remove_tree);
use Cwd qw(abs_path);

sub new {
    my ($class, %args) = @_;
    my $self = {
        base_dir => $args{base_dir} || File::Spec->rel2abs('.ptimeshift/sandbox'),
        original_env => { %ENV },
    };
    make_path($self->{base_dir}) unless -d $self->{base_dir};
    return bless $self, $class;
}

sub create_env {
    my ($self, $id) = @_;
    my $sandbox_path = File::Spec->catdir($self->{base_dir}, $id);
    my $tmp_dir = File::Spec->catdir($sandbox_path, 'tmp');
    my $home_dir = File::Spec->catdir($sandbox_path, 'home');
    
    make_path($tmp_dir, $home_dir);
    
    # Virtualized environment variables
    my %new_env = %{$self->{original_env}};
    
    $new_env{HOME} = $home_dir;
    $new_env{USERPROFILE} = $home_dir if $^O eq 'MSWin32';
    $new_env{TMPDIR} = $tmp_dir;
    $new_env{TEMP}   = $tmp_dir;
    $new_env{TMP}    = $tmp_dir;
    
    # Deterministic anchors
    $new_env{PERL_HASH_SEED} = "42"; 
    $new_env{SOURCE_DATE_EPOCH} = "1704067200"; # 2024-01-01
    
    return {
        path => $sandbox_path,
        env  => \%new_env,
        tmp  => $tmp_dir,
        home => $home_dir,
    };
}

sub cleanup {
    my ($self, $id) = @_;
    my $sandbox_path = File::Spec->catdir($self->{base_dir}, $id);
    remove_tree($sandbox_path) if -d $sandbox_path;
}

1;
