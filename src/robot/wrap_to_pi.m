function angle = wrap_to_pi(angle)
%WRAP_TO_PI Wrap an angle to the range [-pi, pi).

angle = mod(angle + pi, 2*pi) - pi;
end
