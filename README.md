# Reelspan

[![Verify](https://github.com/fatehu/reelspan/actions/workflows/verify.yml/badge.svg)](https://github.com/fatehu/reelspan/actions/workflows/verify.yml) · [Public API](pkg.generated.mbti) · [MIT](LICENSE)

Audit numbered image sequences, locate missing frames and plan sparse render retries in MoonBit.

一组镜头预计交付 48 帧，目录里有 42 条记录。少了哪些帧？哪些文件已经出现两次？Reelspan 根据指定的命名和范围逐项核对，给出可以直接补渲染的连续区间，并把有歧义的记录单列出来。

![离线检查器的示例帧分布，包含缺失、过小和待核对三类问题](docs/preview.png)

## 快速运行

安装 [MoonBit 工具链](https://www.moonbitlang.com/download/)，克隆仓库后在根目录运行。核心算法和内置示例不需要 Node。

```sh
moon check --deny-warn
moon test
moon run cmd/demo
```

内置示例里缺少 1002 和 1003 帧，1004 过小，1006 大小未知。前三帧分两批重试，1006 需要单独核对。

### 浏览器检查器

使用 Node.js 22 构建单文件演示，直接双击 `_build/reelspan.html`。所有处理留在本机，无需服务器或 npm 依赖。

```sh
moon build --target js --release
node tools/build-demo.mjs
```

填写模板和帧范围，拖入实际文件或编辑清单。文件选择器仅使用基本文件名和大小。导出按钮保存当前页的任务、参数和下一页游标。点击“超长序列”可在全部 4,294,967,296 个有符号 32 位帧号上试分页。

### 检查真实目录

以下命令使用上一步生成的 JS 模块。扫描仅查看指定目录里的常规文件，跳过子目录和符号链接。程序不会读取像素、删除已有文件或启动渲染。

```sh
node tools/scan.mjs --dir ./renders --pattern 'shot.####.exr' --frames '1001..1048' --min-bytes 1024 --job-size 4
node tools/scan.mjs --dir ./renders --pattern 'a.%04d.png' --frames=-5..11x2 --offset 0 --limit 50
node tools/scan.mjs --example | node tools/scan.mjs --manifest
```

| 退出码 | 意义 |
| --- | --- |
| 0 | 预期帧均合格，或成功输出帮助和示例 |
| 1 | 有帧缺失、过小或待核对，可从标准输出读 JSON |
| 2 | 输入、目录或参数错误，原因在标准错误 |

### 直接调用

下面的 [快速测试](quickstart_test.mbt) 在同一模块的外部测试中运行。其他 MoonBit 项目引入模块后，在 `moon.pkg` 中导入 `"fatehu/reelspan"`。

```moonbit
test "a missing frame and a short file share one retry" {
  let grid = @reelspan.parse_span("101..105")
  let name = @reelspan.pattern("a.####.exr")
  let files : Array[@reelspan.File] = [
    { path: "a.0101.exr", bytes: Some(7000L), },
    { path: "a.0103.exr", bytes: Some(20L), },
    { path: "a.0104.exr", bytes: None, },
    { path: "a.0105.exr", bytes: Some(5000L), },
  ]
  let audit = @reelspan.audit(name, grid, files, min_bytes=1024L)
  assert_eq(audit.missing.format(), "102")
  assert_eq(audit.small.format(), "103")
  assert_eq(audit.held.format(), "104")
  assert_eq(audit.retry.format(), "102..103")
  let jobs = audit.retry.jobs(8)
  assert_eq(jobs.count, 1L)
  assert_eq(jobs.owner(104), None)
}
```

## 命名和区间规则

- `17`、`-5..11`、`1001..1010x2` 分别表示单帧、闭区间和带正步长的范围。最后一个例子只到 1009，`Span.last` 一定是范围成员。单帧的 `format()` 仅打印帧号，保留步长请使用结构体。
- 只支持一个数字字段。每个 `#` 代表一列，`%d` 不补零，`%04d` 与 `####` 等价。负号占一列，宽度为 4 时 -3 会变为 `-003`。宽度上限 32，更大的编号不会被截断。前后缀按字面值匹配。
- 名字匹配却补零错误、编号越界或不满足步长的记录进入 `issues`。无关文件只计入 `ignored`。一个拼写错误的文件不能替代预期的规范文件名。
- `min_bytes=0` 仅检查存在性。正阈值下，未知字节数进入 `held`。同一规范编号出现多次时，整帧进入 `held`。这类记录不在补帧计划里。
- `good`、`missing`、`small`、`held` 恰好划分预期范围。`retry` 是 `missing` 与 `small` 的并集。检查合格仅说明命名、存在性和要求的大小符合条件，仍需另行确认图像内容。

## 集成和规模

`bridge.scan(text)` 接受 JSON 字符串，返回字符串形式的报告或带 `error` 的对象。用 `node tools/scan.mjs --example` 查看完整输入。重复键和未知字段会被拒绝。JSON 中的 64 位整数使用十进制字符串，包括 `bytes`、`min_bytes`、`offset` 和计数。未知大小时省略 `bytes`。页大小 `limit` 为 1 到 1,024。一页的 `work.next` 供下次查询作 `offset`，最后一页省略该字段。

`Selection` 只保留相邻帧合并后的有序区间。交并差要求两边使用相同的帧网格。`Jobs.at` 和 `Jobs.owner` 基于区间索引定位任务，单个任务不会越过合格帧。扫描成本取决于清单文本、观察到的帧号排序和诊断条目，空缺区间的长度不会增加逐帧存储。

`combine` 把同一网格上的不同输出通道放在一起检查。任一通道需要人工核对时，整帧暂缓联动补渲染。`new.since(old)` 返回同一模板、同一网格上恢复、退化和仍受阻的帧集合。

## 验证与参考

```sh
moon build --target js --release
node tools/check.mjs
node tools/check-docs.mjs
```

[对照测试](tools/check.mjs) 逐帧展开 256 份小清单，核对 10,068 个预期帧的分类和分页后所有任务的覆盖情况。[目录测试](tools/filesystem.mjs) 使用临时目录验证中文文件名、退出状态和只读行为。CI 覆盖 wasm-gc、wasm、JS、native。

[Fileseq 使用指南](https://fileseq.readthedocs.io/en/latest/usage.html) 可用于了解行业里的序列命名习惯。这里有独立的区间语法和补零约定，未实现 Fileseq 兼容层。与外部工具交换时应先按其规则转换模板。

## 开发与许可

核心包只依赖 MoonBit 标准库。项目使用 [MIT](LICENSE) 许可。实现、测试和文档均使用 OpenAI Codex 辅助完成。桌面截图来自本仓库的离线演示。
