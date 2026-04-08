# Free Agent 🤖

Bộ script tự động deploy AI agent local miễn phí với [Ollama](https://ollama.com) + [OpenClaw](https://openclaw.ai).

---

## install-gemma4.sh

Tự động cài **Gemma 4 E4B** (Google DeepMind) via Ollama và cấu hình làm default model cho OpenClaw.

### Tính năng

- ✅ Tự động cài Ollama nếu chưa có
- ✅ Pull model `gemma4:e4b` (~9.6 GB)
- ✅ Thêm provider `ollama-local` vào `openclaw.json`
- ✅ Set `gemma4:e4b` làm default model (alias: `gemma4`)
- ✅ Tự động restart OpenClaw gateway

### Yêu cầu

- macOS (Apple Silicon hoặc Intel)
- [OpenClaw](https://openclaw.ai) đã cài và cấu hình
- `jq` (tự động cài qua Homebrew nếu thiếu)
- Kết nối internet (~9.6 GB download)

### Cài đặt

```bash
# Clone repo
git clone https://github.com/autobytaste-lab/free-agent.git
cd free-agent

# Chạy script
chmod +x install-gemma4.sh
./install-gemma4.sh
```

### Sau khi cài

Dùng trong OpenClaw:
```
/model gemma4
```

Hoặc chat trực tiếp — Gemma 4 E4B đã là default model.

### Model Info

| Property | Value |
|---|---|
| Model | Gemma 4 E4B (Effective 4B) |
| Provider | Google DeepMind |
| Total Params | 8B (4.5B effective) |
| Context Window | 128K tokens |
| Modalities | Text, Image, Audio |
| Ollama Tag | `gemma4:e4b` |
| Size on Disk | ~9.6 GB |

---

## License

MIT
