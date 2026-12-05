<div align="center">

  <p>
    <img src="https://raw.githubusercontent.com/isaiahagi/roblox-ai/main/roblox.png" alt="Roblox" width="56" height="56" />
    &nbsp;&nbsp;
    <img src="https://raw.githubusercontent.com/isaiahagi/roblox-ai/main/claude.png" alt="Claude" width="56" height="56" />
  </p>

  <h1>roblox-ai</h1>

  <p><strong>Better references. Better Roblox experiences.</strong></p>
  <p>A visual reference library for Roblox creators and AI coding agents.<br />Explore UI, gameplay, animation, effects, maps, audio, and more.</p>

  <p>
    <a href="#get-started">Get started</a> ·
    <a href="#browse-the-library">Explore references</a> ·
    <a href="#use-with-ai">Use with AI</a> ·
    <a href="./tools/README.md">Tools &amp; setup</a>
  </p>

  <p>
    <a href="https://github.com/isaiahagi/roblox-ai/stargazers"><img src="https://img.shields.io/github/stars/isaiahagi/roblox-ai?style=flat-square&label=Stars" alt="GitHub stars" /></a>
    <a href="https://github.com/isaiahagi/roblox-ai/issues"><img src="https://img.shields.io/github/issues/isaiahagi/roblox-ai?style=flat-square&label=Issues" alt="GitHub issues" /></a>
    <a href="https://github.com/isaiahagi/roblox-ai"><img src="https://img.shields.io/badge/Roblox-visual%20references-ef4a28?style=flat-square" alt="Roblox visual references" /></a>
  </p>
</div>

<hr />

<h2 id="what-is-roblox-ai">What is roblox-ai?</h2>

<p><strong>roblox-ai is a collection of visual and audio references, not an AI model.</strong> Use it to discover design ideas and give AI assistants real examples to work from instead of relying on vague prompts.</p>

<p>The library includes images, short videos, and sound effects organized into <strong>14 reference collections</strong>. It also provides a local search tool, an MCP server, and ready-made instructions for popular coding agents.</p>

<h2 id="get-started">Get started</h2>

<ol>
  <li><strong>Find your style.</strong> Open a collection below, such as <a href="./ui-styles/">UI styles</a> or <a href="./game-refs/">game references</a>.</li>
  <li><strong>Choose a few examples.</strong> Give your AI assistant 2–5 relevant images, or use the <a href="./tools/README.md">local search tools</a> to find them.</li>
  <li><strong>Describe your goal.</strong> Explain what you like about the references and what should be different in your own game.</li>
  <li><strong>Build and test.</strong> Ask for Roblox Studio / Luau output and check the result across your target devices.</li>
</ol>

<p><strong>Example prompt:</strong></p>

<pre lang="text"><code>I'm building an original Roblox game.
Use the attached images as visual references, not assets to copy.

Create a [shop / HUD / menu / environment] with:
- Style: [colors, layout, typography]
- Platform: [PC, mobile, controller]
- Requirements: [features and performance constraints]

Provide Roblox Studio / Luau implementation details
and explain how to test the result.</code></pre>

<h2 id="browse-the-library">Browse the library</h2>

<p>Jump straight to the kind of reference you need. Some files appear in multiple collections for easier discovery.</p>

<table>
  <thead><tr><th>Collection</th><th>What you'll find</th></tr></thead>
  <tbody>
    <tr><td><a href="./ui-styles/"><strong>UI &amp; menus</strong></a></td><td>Menus, shops, HUDs, buttons and layout inspiration</td></tr>
    <tr><td><a href="./game-refs/"><strong>Games</strong></a></td><td>Gameplay visuals, icons and game design references</td></tr>
    <tr><td><a href="./visual-refs/"><strong>Visual references</strong></a></td><td>Interface styles, icons and sports-inspired designs</td></tr>
    <tr><td><a href="./style-refs/"><strong>Art direction</strong></a></td><td>Mockups, visual styles and overall look-and-feel</td></tr>
    <tr><td><a href="./map-refs/"><strong>Maps &amp; environments</strong></a></td><td>Environment, composition and lighting ideas</td></tr>
    <tr><td><a href="./animations/"><strong>Animation</strong></a> / <a href="./motion-references/"><strong>motion</strong></a></td><td>Character motion, transitions and movement sequences</td></tr>
    <tr><td><a href="./vfx/"><strong>VFX</strong></a> / <a href="./cutscenes/"><strong>cutscenes</strong></a></td><td>Impact effects, particles, cameras and storytelling</td></tr>
    <tr><td><a href="./sfx/"><strong>Sound effects</strong></a></td><td>Interface sounds, impacts, rewards, movement and more</td></tr>
    <tr><td><a href="./thumbnails/"><strong>Thumbnails</strong></a> / <a href="./logos/"><strong>logos</strong></a></td><td>Marketing composition and game branding inspiration</td></tr>
    <tr><td><a href="./roblox-docs/"><strong>Roblox docs</strong></a></td><td>Visuals from Roblox creator documentation</td></tr>
    <tr><td><a href="./previews/"><strong>Previews</strong></a></td><td>Quick browsing across multiple categories</td></tr>
  </tbody>
</table>

<h2 id="use-with-ai">Use with AI</h2>

<p>Want your agent to search the library instead of manually attaching images? The <a href="./tools/README.md"><strong>roblox-refs toolkit</strong></a> offers a local command-line search and an <strong>MCP server</strong> that can find and display reference images.</p>

<p><strong>Ready-made integrations:</strong></p>

<p>
  <a href="./agents/claude-code/SKILL.md">Claude Code</a> ·
  <a href="./agents/codex/AGENTS.md">Codex</a> ·
  <a href="./agents/antigravity/rules.md">Antigravity</a> ·
  <a href="./agents/opencode/">OpenCode</a> ·
  <a href="./agents/grok-cli/GROK.md">Grok CLI</a> ·
  <a href="./agents/grok-build/roblox-refs.mdc">Cursor / Grok Build</a> ·
  <a href="./agents/local-llm/">Local LLMs</a>
</p>

<p>For the installation commands and configuration, see <a href="./tools/README.md"><strong>Tools &amp; setup →</strong></a>. A separate <a href="./skill/SKILL.md">Claude Code skill</a> is also available.</p>

<details>
<summary><strong>Clone only the collections you need</strong></summary>
<br />
<p>The full media library is large. Use a sparse checkout to download selected collections (requires Git):</p>

<pre lang="bash"><code>git clone -c core.longpaths=true --filter=blob:none --sparse https://github.com/isaiahagi/roblox-ai.git
cd roblox-ai
git sparse-checkout set tools skill ui-styles vfx animations</code></pre>

<p>Change the collection names to suit your project. For MCP setup you will also need <a href="https://docs.astral.sh/uv/">uv</a>. Follow the <a href="./tools/README.md">full setup guide</a>.</p>
</details>

<h2 id="project-information">Project information</h2>

<table>
  <tbody>
    <tr><td><strong>Contribute</strong></td><td><a href="./CONTRIBUTING.md">Contribution guidelines</a> — add useful, well-organized references with attribution where possible</td></tr>
    <tr><td><strong>Documentation</strong></td><td><a href="./docs/">Reference guides</a> · <a href="./tools/README.md">Tool documentation</a></td></tr>
    <tr><td><strong>Security</strong></td><td><a href="./SECURITY.md">Security practices and audit details</a></td></tr>
    <tr><td><strong>Updates</strong></td><td><a href="./CHANGELOG.md">Changelog</a></td></tr>
  </tbody>
</table>

<h3>Reference rights</h3>

<p><strong>Reference does not mean free to reuse.</strong> The library includes promotional imagery, documentation visuals, mockups and other inspiration. Create your own work and respect the original creators' rights. To request removal of a file you own, <a href="https://github.com/isaiahagi/roblox-ai/issues/new">open an issue</a>.</p>

<hr />

<div align="center">
  <p><strong>Make something original.</strong></p>
  <p>If the library helps your workflow, <a href="https://github.com/isaiahagi/roblox-ai/stargazers">star the repository</a> or <a href="./CONTRIBUTING.md">contribute references</a>.</p>
</div>
