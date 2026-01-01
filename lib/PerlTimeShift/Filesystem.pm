package PerlTimeShift::Filesystem;

use strict;
use warnings;
use File::Find;
use File::Spec;
use File::Path qw(make_path);
use Digest::SHA;

sub new {
    my ($class, %args) = @_;
    my $self = {
        root => $args{root} || File::Spec->rel2abs('.'),
    };
    return bless $self, $class;
}

sub root { shift->{root} }

use IO::Compress::Gzip qw(gzip $GzipError);
use IO::Uncompress::Gunzip qw(gunzip $GunzipError);

sub snapshot {
    my ($self, $blob_dir, $compress) = @_;
    my %state;
    
    my $root = $self->root;
    find({
        wanted => sub {
            my $path = $File::Find::name;
            if (-d $path) { return; }
            if ($path =~ /\.ptimeshift/) { return; }
            if ($path =~ /storage/) { return; }
            
            my $rel = File::Spec->abs2rel($path, $root);
            
            my $content;
            if (open(my $fh, "<", $path)) {
                binmode($fh);
                local $/ = undef;
                $content = <$fh>;
                close($fh);
            } else {
                return;
            }
            
            my $hash = Digest::SHA::sha256_hex($content);
            $state{$rel} = $hash;
            
            if ($blob_dir) {
                my $dst = File::Spec->catfile($blob_dir, $hash);
                if (! -e $dst && ! -e "$dst.gz") {
                    if ($compress) {
                        gzip \$content => "$dst.gz" or die "Gzip failed: $GzipError\n";
                    } else {
                        if (open(my $wh, ">", $dst)) {
                            binmode($wh);
                            print $wh $content;
                            close($wh);
                        }
                    }
                }
            }
        },
        no_chdir => 1,
    }, $root);
    
    return \%state;
}

sub diff {
    my ($self, $before, $after) = @_;
    my @deltas;
    
    for my $file (keys %$after) {
        if (!exists $before->{$file}) {
            push @deltas, { path => $file, type => 'created', hash => $after->{$file} };
        } elsif ($before->{$file} ne $after->{$file}) {
            push @deltas, { path => $file, type => 'modified', old_hash => $before->{$file}, new_hash => $after->{$file} };
        }
    }
    
    for my $file (keys %$before) {
        if (!exists $after->{$file}) {
            push @deltas, { path => $file, type => 'deleted', hash => $before->{$file} };
        }
    }
    
    return \@deltas;
}

sub restore_file {
    my ($self, $rel_path, $hash, $blob_dir) = @_;
    my $base_src = File::Spec->catfile($blob_dir, $hash);
    my $src = -e "$base_src.gz" ? "$base_src.gz" : $base_src;
    
    if (! -e $src) { die "Hash $hash not found in $blob_dir"; }
    
    my $dst = File::Spec->catfile($self->root, $rel_path);
    my ($volume, $directories, $file) = File::Spec->splitpath($dst);
    if ($directories) { make_path($directories); }
    
    if ($src =~ /\.gz$/) {
        gunzip $src => $dst or die "Gunzip failed: $GunzipError\n";
    } else {
        require File::Copy;
        File::Copy::copy($src, $dst);
    }
}

sub get_file_content {
    my ($self, $hash, $blob_dir) = @_;
    my $base_path = File::Spec->catfile($blob_dir, $hash);
    my $path = -e "$base_path.gz" ? "$base_path.gz" : $base_path;
    
    return "" unless -e $path;
    
    my $content;
    if ($path =~ /\.gz$/) {
        gunzip $path => \$content or die "Gunzip failed: $GunzipError\n";
    } else {
        open(my $fh, "<", $path) or return "";
        binmode($fh);
        local $/ = undef;
        $content = <$fh>;
        close($fh);
    }
    return $content || "";
}

sub unified_diff {
    my ($self, $c1, $c2) = @_;
    my @l1 = split /^/, $c1;
    my @l2 = split /^/, $c2;
    
    # Very basic diff implementation for core perl
    # (In a real app, we'd use Algorithm::Diff, but we are zero-dep)
    # We'll just show the whole file with markers if different for now,
    # or a simple line-by-line comparison.
    
    my $diff = "";
    my $max = @l1 > @l2 ? @l1 : @l2;
    for (my $i = 0; $i < $max; $i++) {
        my $line1 = $l1[$i] // "";
        my $line2 = $l2[$i] // "";
        if ($line1 eq $line2) {
            $diff .= "  $line1";
        } else {
            $diff .= "- $line1" if defined $l1[$i];
            $diff .= "+ $line2" if defined $l2[$i];
        }
    }
    return $diff;
}

1;
