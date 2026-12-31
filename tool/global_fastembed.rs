// Build as an example in the pinned fastembed-rs checkout.
use fastembed::{TextEmbedding, UserDefinedEmbeddingModel, TokenizerFiles, Pooling};
use std::{fs, path::PathBuf, time::Instant};

fn main() -> anyhow::Result<()> {
    let args: Vec<_> = std::env::args_os().collect();
    let root = PathBuf::from(&args[1]);
    let data: serde_json::Value = serde_json::from_slice(&fs::read(&args[2])?)?;
    let texts: Vec<_> = data["pairs"]["windows"]["rows"].as_array().unwrap().iter()
        .map(|r| format!("query: {}", r["source"].as_str().unwrap())).collect();
    let files = TokenizerFiles {
        tokenizer_file: fs::read(root.join("tokenizer.json"))?,
        config_file: fs::read(root.join("config.json"))?,
        tokenizer_config_file: fs::read(root.join("tokenizer_config.json"))?,
        special_tokens_map_file: fs::read(root.join("special_tokens_map.json"))?,
    };
    let mut model = UserDefinedEmbeddingModel::from_file(root.join("model_quantized.onnx"), files);
    model.pooling = Some(Pooling::Mean);
    let mut encoder = TextEmbedding::try_new_from_user_defined(model, Default::default())?;
    let start = Instant::now();
    let embeddings = encoder.embed(texts, Some(1))?;
    eprintln!("{} windows in {:?}", embeddings.len(), start.elapsed());
    serde_json::to_writer(std::io::stdout(), &embeddings)?;
    Ok(())
}
