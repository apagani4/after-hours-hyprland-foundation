return function(a, b)
  if a.day ~= b.day then return a.day < b.day end
  return a.start < b.start
end
