-- FL-15: the empty Usury page says so, in every filter (a bug of 1.3.1: the caption was wiped at once). Case USU-01.
openAddon("Usury")
expectText("No debt records found.")
for _, filter in ipairs({ "All guild", "Active", "Settled (30d)" }) do
    click(filter)
    wait(.3)
    expectText("No debt records found.", "still said under " .. filter)
end
draw()
saveScene("empty")
noErrors()
