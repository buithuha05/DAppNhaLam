import { ethers } from "hardhat";
import { expect } from "chai";

describe("PrivateVoting", function () {
  let contract: any;
  let owner: any;
  let voter1: any;
  let voter2: any;

  // Thời gian hiện tại
  const now = Math.floor(Date.now() / 1000);
  const startTime = now - 100;       // Đã bắt đầu
  const endTime = now + 86400;       // Kết thúc sau 1 ngày

  // Khởi tạo contract trước mỗi test
  beforeEach(async function () {
    [owner, voter1, voter2] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("PrivateVoting");
    contract = await Factory.deploy();
    await contract.waitForDeployment();

    // Tạo cuộc bầu cử mẫu
    await contract.createElection(
      "Bau cu thu nghiem",
      ["Ung vien A", "Ung vien B", "Ung vien C"],
      startTime,
      endTime
    );
  });

  // Test tạo cuộc bầu cử
  it("Tao cuoc bau cu thanh cong", async function () {
    const election = await contract.elections(1);
    expect(election.title).to.equal("Bau cu thu nghiem");
    expect(election.isActive).to.equal(true);
    expect(election.candidateCount).to.equal(3);
  });

  // Test bỏ phiếu hợp lệ
  it("Bo phieu hop le", async function () {
    await contract.connect(voter1).castVote(1, 1);
    const candidate = await contract.candidates(1, 1);
    expect(candidate.voteCount).to.equal(1);
  });

  // Test không cho bỏ phiếu 2 lần
  it("Khong cho bo phieu 2 lan", async function () {
    await contract.connect(voter1).castVote(1, 1);
    await expect(
      contract.connect(voter1).castVote(1, 1)
    ).to.be.revertedWith("Ban da bo phieu roi");
  });

  // Test nhiều người bỏ phiếu
  it("Nhieu nguoi bo phieu chinh xac", async function () {
    await contract.connect(voter1).castVote(1, 1);
    await contract.connect(voter2).castVote(1, 1);
    const candidate = await contract.candidates(1, 1);
    expect(candidate.voteCount).to.equal(2);
  });

  // Test không xem kết quả khi chưa kết thúc
  it("Khong xem ket qua khi chua ket thuc", async function () {
    await expect(
      contract.tallyVotes(1)
    ).to.be.revertedWith("Cuoc bau cu chua ket thuc, chua the xem ket qua");
  });
});