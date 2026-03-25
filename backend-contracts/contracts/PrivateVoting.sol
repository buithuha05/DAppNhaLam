// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract PrivateVoting {

    // Cấu trúc đại diện cho một ứng viên trong cuộc bầu cử
    struct Candidate {
        uint id;          // Mã định danh ứng viên
        string name;      // Tên ứng viên
        uint voteCount;   // Số phiếu bầu nhận được
    }

    // Cấu trúc đại diện cho một cuộc bầu cử
    struct Election {
        uint id;               // Mã định danh cuộc bầu cử
        string title;          // Tiêu đề cuộc bầu cử
        bool isActive;         // Trạng thái: true = đang hoạt động
        uint candidateCount;   // Số lượng ứng viên hiện tại
        uint startTime;        // Thời gian bắt đầu (Unix timestamp)
        uint endTime;          // Thời gian kết thúc (Unix timestamp)
    }

    // Biến đếm tổng số cuộc bầu cử đã tạo
    uint public electionCount;

    // Lưu trữ thông tin các cuộc bầu cử theo ID
    mapping(uint => Election) public elections;

    // Lưu trữ danh sách ứng viên theo từng cuộc bầu cử
    mapping(uint => mapping(uint => Candidate)) public candidates;

    // Lưu trạng thái đã bỏ phiếu của từng địa chỉ trong mỗi cuộc bầu cử
    mapping(uint => mapping(address => bool)) public hasVoted;

    // Hàm tạo cuộc bầu cử mới
    function createElection(
        string memory _title,
        string[] memory _candidateNames,
        uint _startTime,
        uint _endTime
    ) public {
        electionCount++;
        elections[electionCount] = Election({
            id: electionCount,
            title: _title,
            isActive: true,
            candidateCount: 0,
            startTime: _startTime,
            endTime: _endTime
        });

        for (uint i = 0; i < _candidateNames.length; i++) {
            _addCandidate(electionCount, _candidateNames[i]);
        }
    }

    // Hàm nội bộ thêm ứng viên vào cuộc bầu cử
    function _addCandidate(uint _electionId, string memory _name) internal {
        Election storage election = elections[_electionId];
        election.candidateCount++;
        candidates[_electionId][election.candidateCount] = Candidate({
            id: election.candidateCount,
            name: _name,
            voteCount: 0
        });
    }

    // Hàm bỏ phiếu cho một ứng viên
    function castVote(uint _electionId, uint _candidateId) public {
        Election storage election = elections[_electionId];

        // Kiểm tra cuộc bầu cử có tồn tại không
        require(election.id != 0, "Cuoc bau cu khong ton tai");

        // Kiểm tra cuộc bầu cử có đang hoạt động không
        require(election.isActive, "Cuoc bau cu khong hoat dong");

        // Kiểm tra thời gian bầu cử hợp lệ
        require(block.timestamp >= election.startTime, "Cuoc bau cu chua bat dau");
        require(block.timestamp <= election.endTime, "Cuoc bau cu da ket thuc");

        // Kiểm tra người dùng chưa bỏ phiếu trước đó
        require(!hasVoted[_electionId][msg.sender], "Ban da bo phieu roi");

        // Kiểm tra ứng viên có tồn tại không
        require(_candidateId > 0 && _candidateId <= election.candidateCount, "Ung vien khong hop le");

        // Đánh dấu đã bỏ phiếu
        hasVoted[_electionId][msg.sender] = true;

        // Cộng phiếu cho ứng viên
        candidates[_electionId][_candidateId].voteCount++;
    }

    // Hàm đóng cuộc bầu cử
    function closeElection(uint _electionId) public {
        Election storage election = elections[_electionId];

        // Kiểm tra cuộc bầu cử tồn tại
        require(election.id != 0, "Cuoc bau cu khong ton tai");

        // Chỉ đóng được khi đã hết thời gian
        require(block.timestamp > election.endTime, "Cuoc bau cu chua ket thuc");

        // Đánh dấu không còn hoạt động
        election.isActive = false;
    }

    // Hàm công bố kết quả - Reveal Phase
    function tallyVotes(uint _electionId) public view returns (
        string[] memory names,
        uint[] memory voteCounts
    ) {
        Election storage election = elections[_electionId];

        // Kiểm tra cuộc bầu cử tồn tại
        require(election.id != 0, "Cuoc bau cu khong ton tai");

        // Chỉ công bố kết quả khi đã kết thúc
        require(
            block.timestamp > election.endTime || !election.isActive,
            "Cuoc bau cu chua ket thuc, chua the xem ket qua"
        );

        // Khởi tạo mảng kết quả
        names = new string[](election.candidateCount);
        voteCounts = new uint[](election.candidateCount);

        // Duyệt qua tất cả ứng viên và lấy kết quả
        for (uint i = 1; i <= election.candidateCount; i++) {
            names[i - 1] = candidates[_electionId][i].name;
            voteCounts[i - 1] = candidates[_electionId][i].voteCount;
        }

        return (names, voteCounts);
    }
}