Trên 12f0168, _fit.py 9–31 và v4_data.py 88–108. CAT điền UNKNOWN rồi mã hóa one-hot, giá trị mới khi dự báo không bật cột nào. NUM đổi vô cực thành thiếu, điền trung vị rồi chuẩn hóa. Mọi bộ biến đổi chỉ học từ tập train. Không mã hóa mã người hay mục tiêu theo người. Mã người dùng để lọc lịch sử. CL3 dùng backlog thực, ontime 0,5, experience 0, done 0. test_cold chỉ kiểm hai giá trị mặc định của lịch sử rỗng. Nó không kiểm sai số, tính khả thi hoặc quyết định giao việc.

tests/test_v4.py 15–17

def test_cold():
    d=history([],0,1,10)
    assert (d['ontime'],d['ratio'])==(.5,1)
