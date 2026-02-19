-- ==========================================
-- Supabase Setup สำหรับระบบโปรโมชัน/รางวัล
-- ==========================================

-- 1. สร้าง function สำหรับสร้าง reward code อัตโนมัติ
-- รูปแบบ: YIW-YYYYMMDD-HHMMSS-XXXXXX (ตรงกับ buildRewardCode ในแอป)
CREATE OR REPLACE FUNCTION generate_reward_code()
RETURNS TRIGGER AS $$
BEGIN
  -- สร้าง code จาก created_at และ user_id
  NEW.code := 'YIW-' || 
              TO_CHAR(COALESCE(NEW.created_at, NOW()), 'YYYYMMDD-HH24MISS') || '-' ||
              UPPER(SUBSTRING(REPLACE(NEW.user_id::TEXT, '-', ''), 1, 6));
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 2. สร้าง function สำหรับกำหนดวันหมดอายุ (30 วัน)
CREATE OR REPLACE FUNCTION set_reward_expiry()
RETURNS TRIGGER AS $$
BEGIN
  NEW.expires_at := COALESCE(NEW.expires_at, NOW() + INTERVAL '30 days');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. สร้าง trigger สำหรับสร้าง code อัตโนมัติ
DROP TRIGGER IF EXISTS trg_reward_code ON rewards_redemptions;
CREATE TRIGGER trg_reward_code 
  BEFORE INSERT ON rewards_redemptions 
  FOR EACH ROW 
  EXECUTE FUNCTION generate_reward_code();

-- 4. สร้าง trigger สำหรับกำหนดวันหมดอายุ
DROP TRIGGER IF EXISTS trg_reward_expiry ON rewards_redemptions;
CREATE TRIGGER trg_reward_expiry 
  BEFORE INSERT ON rewards_redemptions 
  FOR EACH ROW 
  EXECUTE FUNCTION set_reward_expiry();

-- 5. เปิด Realtime สำหรับตาราง rewards_redemptions
ALTER PUBLICATION supabase_realtime ADD TABLE rewards_redemptions;

-- 6. สร้าง RLS policies สำหรับ rewards_redemptions
ALTER TABLE rewards_redemptions ENABLE ROW LEVEL SECURITY;

-- Policy: ผู้ใช้ดูได้เฉพาะของตัวเอง
DROP POLICY IF EXISTS "Users can view their own rewards" ON rewards_redemptions;
CREATE POLICY "Users can view their own rewards" 
  ON rewards_redemptions 
  FOR SELECT 
  USING (auth.uid() = user_id);

-- Policy: Admin ดูได้ทุก reward (สำหรับสแกน QR)
DROP POLICY IF EXISTS "Admins can view all rewards" ON rewards_redemptions;
CREATE POLICY "Admins can view all rewards" 
  ON rewards_redemptions 
  FOR SELECT 
  USING (
    EXISTS (
      SELECT 1 FROM profiles 
      WHERE profiles.id = auth.uid() 
      AND profiles.role = 'admin'
    )
  );

-- Policy: ผู้ใช้แลกรางวัลได้เฉพาะของตัวเอง
DROP POLICY IF EXISTS "Users can redeem rewards" ON rewards_redemptions;
CREATE POLICY "Users can redeem rewards" 
  ON rewards_redemptions 
  FOR INSERT 
  WITH CHECK (auth.uid() = user_id);

-- Policy: Admin อัพเดทสถานะได้ทุก reward (เมื่อสแกนและใช้งาน)
DROP POLICY IF EXISTS "Admins can update reward status" ON rewards_redemptions;
CREATE POLICY "Admins can update reward status" 
  ON rewards_redemptions 
  FOR UPDATE 
  USING (
    EXISTS (
      SELECT 1 FROM profiles 
      WHERE profiles.id = auth.uid() 
      AND profiles.role = 'admin'
    )
  );

-- 7. ตรวจสอบ code ที่มีอยู่
-- รันคำสั่งนี้เพื่อดูว่า code เป็น NULL หรือไม่
SELECT id, code, created_at, user_id, status
FROM rewards_redemptions 
ORDER BY created_at DESC 
LIMIT 10;

-- 8. อัพเดท code เดิมที่เป็น NULL (ถ้ามี)
-- ⚠️ ต้องรันคำสั่งนี้ถ้าเห็น code เป็น NULL
UPDATE rewards_redemptions
SET code = 'YIW-' || 
           TO_CHAR(created_at AT TIME ZONE 'UTC', 'YYYYMMDD-HH24MISS') || '-' ||
           UPPER(SUBSTRING(REPLACE(user_id::TEXT, '-', ''), 1, 6))
WHERE code IS NULL;

-- 9. อัพเดท expires_at เดิมที่เป็น NULL (ถ้ามี)
UPDATE rewards_redemptions
SET expires_at = created_at + INTERVAL '30 days'
WHERE expires_at IS NULL;

-- 10. ตรวจสอบหลัง UPDATE (ต้องเห็น code มีค่าแล้ว)
SELECT id, code, expires_at, status
FROM rewards_redemptions 
ORDER BY created_at DESC 
LIMIT 5;

-- ==========================================
-- ทดสอบ (ถ้าต้องการ)
-- ==========================================
-- ⚠️ ระวัง: ต้องแทน 'YOUR_USER_ID_HERE' ด้วย user_id จริงจาก profiles
-- หา user_id ได้จาก: SELECT id FROM auth.users LIMIT 1;

-- INSERT INTO rewards_redemptions (user_id, reward_title, points_spent)
-- VALUES ('YOUR_USER_ID_HERE', 'ทดสอบ', 0);
-- 
-- SELECT code, expires_at, status FROM rewards_redemptions 
-- ORDER BY created_at DESC 
-- LIMIT 1;
