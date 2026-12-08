function c = safe_subtract(a, b)
%SAFE_SUBTRACT a - b, or NaN if either value is missing.

if isnan(a) || isnan(b)
    c = NaN;
else
    c = a - b;
end
end
