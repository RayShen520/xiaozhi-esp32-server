-- liquibase formatted sql

-- changeset xiaozhi:202603210000 
-- 添加 GPT-SoVITS TTS 模型配置
INSERT IGNORE INTO ai_model_config (id, model_type, model_code, model_name, is_default, is_enabled, config_json, doc_link, remark, sort, creator, create_date, updater, update_date) 
VALUES (
    'gpt_sovits_001',
    'TTS',
    'GPT-SoVITS',
    'GPT-SoVITS v2pro',
    1,
    1,
    '{"type":"gpt_sovits","base_url":"http://localhost:9880","api_version":"v2pro","model":"v2pro"}',
    'https://github.com/RVC-Boss/GPT-SoVITS',
    'GPT-SoVITS 语音克隆 v2pro 版本',
    1,
    1,
    NOW(),
    1,
    NOW()
);

-- changeset xiaozhi:202603210001
-- 添加 Fish Speech TTS 模型配置
INSERT IGNORE INTO ai_model_config (id, model_type, model_code, model_name, is_default, is_enabled, config_json, doc_link, remark, sort, creator, create_date, updater, update_date) 
VALUES (
    'fish_speech_001',
    'TTS',
    'Fish-Speech',
    'Fish Speech',
    0,
    1,
    '{"type":"fish_speech","base_url":"http://localhost:8173","api_version":"v1"}',
    'https://github.com/fishaudio/fish-speech',
    'Fish Speech 语音克隆',
    2,
    1,
    NOW(),
    1,
    NOW()
);
