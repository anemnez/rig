--- rig-core's unit tests, conducted once by cargo nextest and adopted case by case: upstream's tests and the house
--- commits' proofs alike. Only rig-core is the fork's release (rig-core and the rig-derive it may take); the other
--- members are upstream's integrations, which neither the house nor Substrate builds.

-- The stale artifact goes first, so a nextest that dies before writing (a compile error) leaves nothing behind and
-- the adoption fails on "matched nothing", never a previous run's verdicts.
local deputy = prova.fixture("nextest-junit", Scope.File, function()
	local artifact = prova.root .. "/target/nextest/prova/junit.xml"
	fs.remove_all(artifact)
	shell.run(
		{ "cargo", "nextest", "run", "-p", "rig-core", "--profile", "prova",
			"--tool-config-file", "prova:" .. prova.root .. "/.prova/nextest.toml" },
		{ cwd = prova.root, merge_stderr = true, timeout = "1800s" }
	)
	return artifact
end)

prova.test("rig-core's unit-test account holds: every nextest case adopted", {
	requires = { "cargo-nextest" },
	locks = { prova.writes("cargo") },
}, function(t)
	junit.verify(t, { results = t:use(deputy) })
end)

-- One proof per house commit, each the commit it proves (D's ruling: the fork's gate is upstream's tests plus a
-- proof of each house commit). A house commit whose proof is renamed or gone is red here by name, never a gate that
-- quietly stopped proving it.
local HOUSE = {
	{ commit = "0b56afdc4", case = "completion::message::tests::house_video_constructors_keep_their_source" },
	{ commit = "816242696", case = "providers::openrouter::completion::tests::house_top_level_data_images_are_the_answer" },
	{ commit = "a8ecdd42b", case = "providers::openrouter::completion::tests::house_assistant_image_url_parts_are_images" },
	{ commit = "a3a4f41de", case = "providers::openai::completion::tests::test_user_message_with_tool_results_and_text_keeps_the_text" },
	{ commit = "a3a4f41de", case = "providers::openrouter::completion::tests::house_tool_results_and_text_keep_the_text" },
}

prova.test("each house commit's proof is in the account and passed", {
	requires = { "cargo-nextest" },
	locks = { prova.writes("cargo") },
}, function(t)
	local report = junit.load(t:use(deputy))
	for _, h in ipairs(HOUSE) do
		local outcome = nil
		for _, c in ipairs(report.cases) do
			if c.name == h.case or c.name:sub(-#h.case) == h.case then
				outcome = c.outcome
			end
		end
		t:expect(outcome, h.commit .. "'s proof, " .. h.case):equals("passed")
	end
end)
