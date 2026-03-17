## 开发与 Git 使用规范

本文档为仓库的最小可执行 Git 规范，包含分支策略、提交流程、备份与恢复方法，便于团队与自动化工具使用。

1. 分支策略
- `main`：生产分支，仅允许通过 PR 合并且 CI 通过的代码进入。
- `develop`：开发集成分支，所有 `feature/*` 合并到此分支，CI 可部署到 dev 环境。
- `feature/<name>`：功能分支，开发完成后发 PR 到 `develop`。
- `release/<version>`：发布准备分支，测试通过后合并到 `main` 并打 tag。
- `hotfix/<name>`：线上紧急修复，从 `main` 建立，修复后合并回 `main` 与 `develop`。

2. 提交规范（建议）
- 采用 Conventional Commits 格式：`type(scope?): subject`，例如：
  - `feat(api): add health check endpoint`
  - `fix(auth): correct token expiry`
- 常见 type：`feat`, `fix`, `docs`, `chore`, `refactor`, `perf`。

3. PR 与合并
- 每个 PR 应包含：改动说明、复现/验证步骤、关联 issue（如有）。
- PR 要求：至少 1 位 reviewer、CI 通过。合并时优先使用 `Squash and merge` 或 `Rebase` 保持主历史清晰。

4. CI/CD 映射建议
- `develop` → 自动部署到 dev 环境（自动化测试/集成）。
- `release/*` → 部署到 staging/test 环境。
- `main` 或 `tag` → 构建带版本的 artifact（如 Docker 镜像 `app:vX.Y.Z`）并部署到生产。

5. 版本与发布
- 使用 Git tag 记录发布：
  - `git tag -a v1.2.0 -m "release v1.2.0"`
  - `git push origin v1.2.0`
- 生产部署应基于 tag 或明确的可复现的 artifact（不要从任意分支直接在 prod 上跑源码）。

6. 备份当前可运行状态（推荐流程）
- 手动步骤（在 PowerShell）：
```
cd <repo-root>
git status
git add .
git commit -m "backup: runnable snapshot YYYY-MM-DD"
git push origin HEAD:refs/heads/backup/runnable-YYYYMMDD-HHMMSS
git tag -a backup-YYYYMMDD-HHMMSS -m "backup runnable snapshot YYYY-MM-DD"
git push origin backup-YYYYMMDD-HHMMSS
```
- 我们在仓库提供了一个方便的脚本：`scripts/backup_push.ps1`，可一键执行（见下文）。

7. 恢复方法
- 使用分支：`git checkout backup/runnable-YYYYMMDD-HHMMSS`。
- 使用 tag 并建立工作分支：
```
git checkout -b restore-from-backup tags/backup-YYYYMMDD-HHMMSS
```

8. 敏感信息和配置
- 不要把密码、私钥、.env 含敏感信息的文件提交到仓库。
- 在 CI/CD 与部署环境使用 Secrets（如 GitHub Secrets / Vault / Kubernetes Secrets）。

9. 常用命令速查
- 新建并切换分支：`git checkout -b feature/xxx`
- 查看状态：`git status`
- 暂存并提交：`git add .`；`git commit -m "msg"`
- 推送当前分支：`git push -u origin feature/xxx`
- 查看提交历史：`git log --oneline --graph --all`

如果需要，我可以继续：添加 PR 模板、配置 `CODEOWNERS`、或在仓库中加入一个示例 GitHub Actions 流水线。
