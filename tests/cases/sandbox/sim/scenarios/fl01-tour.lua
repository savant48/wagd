-- FL-01: every tab in both languages and both themes, then a /reload. Cases HUB-01, HUB-02, SET-01, SET-02, HOME-01, CAL-01.
openAddon()
local pages = {
    en = { "Home", "Raids & Wishlist", "Rosters & Members", "Calendar", "Professions", "Bank", "Usury", "Settings" },
    uk = { "Головна", "Рейди & Вішліст", "Ростери & Склад", "Календар", "Професії", "Банк", "Лихварство", "Налаштування" },
}
for _, look in ipairs({ { "en", "Modern" }, { "uk", "Модерн" }, { "uk", "Гібрид" }, { "en", "Hybrid" } }) do
    nav(addon().language == "en" and "Settings" or "Налаштування")
    click(look[1] == "en" and "English" or "Українська")
    wait(.5)
    -- The theme is a dropdown: open it on the current name, then pick.
    local T = addon().ThemeManager
    local id = (look[2] == "Modern" or look[2] == "Модерн") and "modern" or "hybrid"
    if T.theme ~= id then
        click(T.name(T.theme))
        wait(.3)
        click(T.name(id))
    end
    wait(.5)
    expect(addon().language == look[1], "language is " .. look[1])
    expect(T.theme == id, "theme is " .. id)
    for i, page in ipairs(pages[look[1]]) do
        nav(page)
        expect(addon().hub.section ~= nil, "a section is open")
        draw()
        if page == "Home" then expectText("3 online") end
        if page == "Calendar" then expectText("No events on this day") end
        if i <= 2 or i == 8 then saveScene(look[1] .. "-" .. (i == 1 and "home" or i == 2 and "raids" or "settings") .. "-" .. #look[2]) end
    end
end
noErrors()
reload()
wait(2)
expect(addon().language == "en", "the language survives /reload")
noErrors()
