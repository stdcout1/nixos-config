vim.api.nvim_create_autocmd('FileType', {
    pattern = {'<filetype>'},
    callback = function () vim.treeseitter.start() end,
})
