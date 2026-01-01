package PerlTimeShift::Snapshot;

use strict;
use warnings;
use JSON::PP;
use Time::HiRes qw(gettimeofday time);
use File::Spec;

sub new {
    my ($class, %args) = @_;
    my $self = {
        id           => $args{id} || sprintf("%d.%06d", gettimeofday()),
        command      => $args{command} || "",
        args         => $args{args} || [],
        cwd          => $args{cwd} || File::Spec->rel2abs('.'),
        env_before   => $args{env_before} || { %ENV },
        env_after    => $args{env_after} || {},
        state_before => $args{state_before} || {},
        state_after  => $args{state_after} || {},
        stdin        => defined $args{stdin} ? $args{stdin} : "",
        stdout       => defined $args{stdout} ? $args{stdout} : "",
        stderr       => defined $args{stderr} ? $args{stderr} : "",
        exit_code    => defined $args{exit_code} ? $args{exit_code} : 0,
        start_time   => $args{start_time} || time(),
        end_time     => defined $args{end_time} ? $args{end_time} : 0,
        deltas       => $args{deltas} || [],
        events       => $args{events} || [],
        signature    => $args{signature} || "",
    };
    return bless $self, $class;
}

# Accessors
sub id           { shift->{id} }
sub command      { shift->{command} }
sub args         { shift->{args} }
sub cwd          { shift->{cwd} }
sub env_before   { shift->{env_before} }
sub env_after    { $_[0]->{env_after} = $_[1] if @_ > 1; $_[0]->{env_after} }
sub state_before { $_[0]->{state_before} = $_[1] if @_ > 1; $_[0]->{state_before} }
sub state_after  { $_[0]->{state_after} = $_[1] if @_ > 1; $_[0]->{state_after} }
sub stdout       { $_[0]->{stdout} = $_[1] if @_ > 1; $_[0]->{stdout} }
sub stderr       { $_[0]->{stderr} = $_[1] if @_ > 1; $_[0]->{stderr} }
sub exit_code    { $_[0]->{exit_code} = $_[1] if @_ > 1; $_[0]->{exit_code} }
sub end_time     { $_[0]->{end_time} = $_[1] if @_ > 1; $_[0]->{end_time} }
sub deltas       { $_[0]->{deltas} = $_[1] if @_ > 1; $_[0]->{deltas} }
sub start_time   { shift->{start_time} }

use Encode qw(encode_utf8);

sub _deep_stringify {
    my ($self, $val) = @_;
    if (ref $val eq 'HASH') {
        my %new;
        for my $k (keys %$val) { $new{$k} = $self->_deep_stringify($val->{$k}); }
        return \%new;
    } elsif (ref $val eq 'ARRAY') {
        my @new;
        for my $item (@$val) { push @new, $self->_deep_stringify($item); }
        return \@new;
    } elsif (defined $val) {
        return "$val"; # Force to string
    }
    return undef;
}

sub serialize {
    my ($self) = @_;
    my %data;
    for my $key (qw(id command args cwd env_before env_after state_before state_after stdin stdout stderr exit_code start_time end_time deltas events signature)) {
        $data{$key} = $self->{$key};
    }
    my $normalized = $self->_deep_stringify(\%data);
    my $json = JSON::PP->new->canonical(1)->encode($normalized);
    return encode_utf8($json);
}

sub _get_sign_string {
    my ($self) = @_;
    my %data;
    for my $key (qw(id command args cwd env_before env_after state_before state_after stdin stdout stderr exit_code start_time end_time deltas events)) {
        $data{$key} = $self->{$key};
    }
    my $normalized = $self->_deep_stringify(\%data);
    return encode_utf8(JSON::PP->new->canonical(1)->encode($normalized));
}

sub sign {
    my ($self, $secret) = @_;
    require Digest::SHA;
    my $bytes = $self->_get_sign_string();
    my $secret_bytes = encode_utf8($secret);
    $self->{signature} = Digest::SHA::sha256_hex($secret_bytes . $bytes);
}

sub verify {
    my ($self, $secret) = @_;
    require Digest::SHA;
    my $current_sig = $self->{signature};
    my $bytes = $self->_get_sign_string();
    my $secret_bytes = encode_utf8($secret);
    my $expected_sig = Digest::SHA::sha256_hex($secret_bytes . $bytes);
    return $current_sig eq $expected_sig;
}

sub add_event {
    my ($self, $type, $message) = @_;
    push @{$self->{events}}, {
        time => time(),
        type => $type,
        msg  => $message,
    };
}

sub deserialize {
    my ($class, $json) = @_;
    my $data = JSON::PP->new->utf8->decode($json);
    return $class->new(%$data);
}

sub formatted_time {
    my ($self, $epoch) = @_;
    $epoch ||= $self->start_time;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime($epoch);
    return sprintf("%04d-%02d-%02d %02d:%02d:%02d", 
        $year + 1900, $mon + 1, $mday, $hour, $min, $sec);
}

use IO::Compress::Gzip qw(gzip $GzipError);
use IO::Uncompress::Gunzip qw(gunzip $GunzipError);

sub save {
    my ($self, $dir, $compress) = @_;
    my $ext = $compress ? ".json.gz" : ".json";
    my $path = File::Spec->catfile($dir, $self->id . $ext);
    
    my $content = $self->serialize;
    
    if ($compress) {
        gzip \$content => $path or die "Compression failed: $GzipError\n";
    } else {
        open my $fh, '>', $path or die "Cannot save snapshot: $!";
        binmode $fh;
        print $fh $content;
        close $fh;
    }
    return $path;
}

sub load {
    my ($class, $file) = @_;
    my $content;
    
    if ($file =~ /\.gz$/) {
        gunzip $file => \$content or die "Decompression failed: $GunzipError\n";
    } else {
        open my $fh, '<', $file or die "Cannot load snapshot $file: $!";
        binmode $fh;
        local $/;
        $content = <$fh>;
        close $fh;
    }
    
    if (!$content || length($content) < 2) {
        die "Snapshot $file is empty or corrupted.\n";
    }
    
    my $data = eval { JSON::PP->new->utf8->decode($content) };
    if ($@) {
        die "Snapshot $file contains invalid JSON: $@\n";
    }
    return $class->new(%$data);
}

1;
